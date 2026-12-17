#!/usr/bin/env python3
"""Seed the local Spring API through its public endpoints (Python stdlib only)."""
import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
import sys
import time
import uuid
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen


USERS = [("minh", "Minh Demo"), ("lan", "Lan Demo"), ("huy", "Huy Demo")]
DEFAULT_PASSWORD = "Demo12345!"


def stable_id(key):
    return str(uuid.UUID(bytes=hashlib.sha256(key.encode()).digest()[:16], version=4))


class ApiFailure(RuntimeError):
    def __init__(self, status, body):
        self.status = status
        self.code = body.get("error", {}).get("code") if isinstance(body, dict) else None
        super().__init__(f"API {status}: {body}")


class Client:
    def __init__(self, base, name):
        self.base = base.rstrip("/")
        self.device = stable_id("finance-demo-device-" + name)
        self.token = None
        self.user = None

    def call(self, method, path, data=None, key=None):
        headers = {"Content-Type": "application/json", "X-Device-Id": self.device}
        if self.token:
            headers["Authorization"] = "Bearer " + self.token
        if key:
            headers["Idempotency-Key"] = stable_id("finance-demo-" + key)
        request = Request(self.base + path, method=method, headers=headers,
                          data=None if data is None else json.dumps(data).encode())
        try:
            with urlopen(request, timeout=15) as response:
                raw = response.read()
                return json.loads(raw) if raw else {}
        except HTTPError as error:
            raw = error.read().decode()
            try:
                body = json.loads(raw)
            except ValueError:
                body = {"message": raw[:300]}
            raise ApiFailure(error.code, body) from None

    def all(self, path):
        result, page = [], 1
        while True:
            separator = "&" if "?" in path else "?"
            response = self.call("GET", path + separator + urlencode({"page": page, "pageSize": 100}))
            if isinstance(response, list):
                return response
            result.extend(response.get("data", response.get("items", [])))
            if page >= response.get("pagination", {}).get("totalPages", 1):
                return result
            page += 1

    def authenticate(self, name, display, password):
        body = {"email": name + "@example.test", "password": password, "platform": "android"}
        try:
            result = self.call("POST", "/auth/register", {
                **body, "displayName": display, "timezone": "Asia/Ho_Chi_Minh",
            })
        except ApiFailure as error:
            if error.code != "EMAIL_ALREADY_REGISTERED":
                raise
            result = self.call("POST", "/auth/login", body)
        self.token, self.user = result["accessToken"], result["user"]


def wait_for_api(base, seconds):
    deadline = time.monotonic() + seconds
    while True:
        try:
            with urlopen(base.rstrip("/") + "/actuator/health", timeout=3) as response:
                if json.load(response).get("status") == "UP":
                    return
        except (URLError, TimeoutError, ValueError):
            pass
        if time.monotonic() >= deadline:
            raise RuntimeError(f"API did not become healthy within {seconds}s: {base}")
        time.sleep(2)


def seed(base, password, now=None):
    today = now or datetime.now(timezone.utc)
    month = today.strftime("%Y-%m")
    previous = today.replace(day=1)
    previous = previous.replace(year=previous.year - 1, month=12) if previous.month == 1 else previous.replace(month=previous.month - 1)

    def date(day, prior=False):
        target = previous if prior else today
        return target.replace(day=day,
                              hour=8, minute=0, second=0, microsecond=0).isoformat()

    clients = []
    for name, display in USERS:
        client = Client(base, name)
        client.authenticate(name, display, password)
        clients.append(client)
        categories = {c["name"]: c["id"] for c in client.all("/categories")}
        existing_buckets = {b["id"] for b in client.all("/buckets")}
        existing_entries = {e["id"] for e in client.all("/entries")}
        buckets = {}
        for label, target, category in [("[Demo] An uong", "250.00", "Food"),
                                          ("[Demo] Hoa don hang thang", "650.00", "Bills")]:
            bid = stable_id(client.user["id"] + label)
            if bid not in existing_buckets:
                client.call("POST", "/buckets", {"id": bid, "name": label,
                    "monthlyTarget": target, "categoryIds": [categories[category]]})
            buckets[category] = bid
        for key, title, amount, category, kind, day, prior in [
            ("salary", "Luong thang", "1800.00", "Salary", "income", 1, False),
            ("rent", "Tien thue nha", "350.00", "Bills", "expense", 1, False),
            ("internet", "Internet hang thang", "12.00", "Bills", "expense", 3, False),
            ("software", "Goi phan mem", "19.99", "Bills", "expense", 4, False),
            ("lunch", "An trua", "4.50", "Food", "expense", 5, False),
            ("coffee", "Ca phe", "2.50", "Food", "expense", 7, False),
            ("fuel", "Xang xe", "8.00", "Transport", "expense", 9, False),
            ("shopping", "Do dung ca nhan", "25.00", "Shopping", "expense", 10, False),
            ("old-food", "An uong thang truoc", "160.00", "Food", "expense", 10, True),
            ("old-bills", "Hoa don thang truoc", "410.00", "Bills", "expense", 5, True),
        ]:
            period = previous.strftime("%Y-%m") if prior else month
            eid = stable_id(client.user["id"] + key + period)
            if eid in existing_entries:
                continue
            client.call("POST", "/entries", {
                "id": eid, "type": kind,
                "name": title, "amount": amount, "occurredAt": date(day, prior),
                "categoryId": categories[category], "bucketId": buckets.get(category),
                "note": "Demo seed v1 · " + period,
            })
        print(f"Ready: {client.user['email']} (personal entries + buckets)", flush=True)

    owner = clients[0]
    group_ids = []
    for label, description, expenses in [
        ("[Demo] Nha chung", "Tien nha va sinh hoat chung", [
            ("Dien nuoc nha chung", "60.00", "Bills", 0),
            ("Di cho chung", "45.00", "Food", 1)]),
        ("[Demo] Du lich", "Chi phi chuyen di cua Minh, Lan, Huy", [
            ("Taxi san bay", "30.00", "Transport", 2),
            ("An toi cung nhom", "90.00", "Food", 0)]),
    ]:
        group = next((g for g in owner.all("/groups") if g["name"] == label), None)
        if group is None:
            group = owner.call("POST", "/groups", {"name": label, "description": description})
        gid = group["id"]
        group_ids.append(gid)
        current = owner.call("GET", f"/groups/{gid}")
        member_ids = {m["userId"] for m in current["members"]}
        missing = [c for c in clients[1:] if c.user["id"] not in member_ids]
        if missing:
            invitation = owner.call("POST", f"/groups/{gid}/invitations", {"expiresInHours": 24, "maxUses": len(missing)})
            for client in missing:
                client.call("POST", f"/invitations/{invitation['code']}/accept")
        existing = {e["title"] for e in owner.all(f"/groups/{gid}/expenses")}
        for title, amount, category, payer in expenses:
            title = title + " · " + month
            if title in existing:
                continue
            clients[payer].call("POST", f"/groups/{gid}/expenses", {
                "title": title, "totalAmount": amount, "category": category,
                "payerUserId": clients[payer].user["id"], "splitMethod": "equal",
                "participants": [{"userId": c.user["id"]} for c in clients],
                "occurredAt": date(6), "note": "Demo seed v1",
            }, key=gid + title)
        print(f"Ready: {label} (3 members, shared expenses)", flush=True)

    gid = group_ids[0]
    note = "Demo seed v1 · Hoan tra · " + month
    repayments = owner.all(f"/groups/{gid}/repayments")
    repayment = next((r for r in repayments if r.get("note") == note), None)
    if repayment is None:
        repayment = clients[2].call("POST", f"/groups/{gid}/repayments", {
            "toUserId": owner.user["id"], "amount": "10.00", "paidAt": date(8), "note": note,
        }, key=gid + note)
    if repayment["status"] == "pending":
        owner.call("POST", f"/groups/{gid}/repayments/{repayment['id']}/confirm")
    print("Seed completed. Existing records were preserved; reruns do not duplicate fixtures.", flush=True)
    return {"month": month, "users": [c.user["email"] for c in clients], "groups": group_ids}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-url", default=os.environ.get("API_BASE_URL", "http://localhost:8081"))
    parser.add_argument("--wait-seconds", type=int, default=180)
    args = parser.parse_args()
    wait_for_api(args.base_url, args.wait_seconds)
    seed(args.base_url, os.environ.get("DEMO_PASSWORD", DEFAULT_PASSWORD))


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, URLError, TimeoutError) as error:
        print(f"Seed failed: {error}", file=sys.stderr)
        sys.exit(1)
