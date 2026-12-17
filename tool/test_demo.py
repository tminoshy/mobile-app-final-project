#!/usr/bin/env python3
"""Live acceptance check: real logins, fixture content, and duplicate-free reruns."""
import os
from decimal import Decimal

from seed_demo import Client, DEFAULT_PASSWORD, USERS, seed, wait_for_api


def snapshot(base, password):
    result = {}
    for name, display in USERS:
        client = Client(base, name)
        client.authenticate(name, display, password)
        entries = client.all('/entries')
        buckets = client.all('/buckets')
        groups = [g for g in client.all('/groups') if g['name'].startswith('[Demo]')]
        assert len(groups) == 2, (name, 'expected 2 demo groups')
        assert len(buckets) >= 2
        assert len([e for e in entries if (e.get('note') or '').startswith('Demo seed v1')]) >= 10
        assert len([e for e in entries if e.get('isShared')]) >= 4
        assert all(e['currency'] == 'USD' for e in entries)
        shared = {}
        for group in groups:
            gid = group['id']
            detail = client.call('GET', '/groups/' + gid)
            assert len(detail['members']) == 3
            expenses = client.all(f'/groups/{gid}/expenses')
            assert len(expenses) >= 2
            for expense in expenses:
                assert sum(Decimal(str(p['amount'])) for p in expense['splits']) == Decimal(str(expense['totalAmount']))
            shared[gid] = sorted(e['id'] for e in expenses)
        result[name] = {
            'entries': sorted(e['id'] for e in entries),
            'buckets': sorted(b['id'] for b in buckets),
            'groups': shared,
        }
        print(f"Verified login/content: {client.user['email']} ({len(entries)} entries)", flush=True)
    return result


def main():
    base = os.environ.get('API_BASE_URL', 'http://localhost:8081')
    password = os.environ.get('DEMO_PASSWORD', DEFAULT_PASSWORD)
    wait_for_api(base, 30)
    before = snapshot(base, password)
    seed(base, password)
    after = snapshot(base, password)
    assert before == after, 'Seeding again changed fixture IDs or record counts'
    print('PASS: three real logins, personal/group data, exact shares, and idempotent seeding.', flush=True)


if __name__ == '__main__':
    main()
