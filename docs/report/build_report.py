from pathlib import Path
import re
import subprocess
from docx import Document
from docx.shared import Cm, Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
WORK = Path('/tmp/finance-report')
WORK.mkdir(parents=True, exist_ok=True)
OUT = ROOT / 'docs/report/Bao_cao_Finance_Tracker.docx'

COMMON = '''graph [fontname="DejaVu Sans", bgcolor="white", pad="0.18", nodesep="0.3", ranksep="0.35", dpi=180];
node [fontname="DejaVu Sans", fontsize=11, shape=box, style="rounded,filled", fillcolor="#F4F6F8", color="#9AA3AD", margin="0.13,0.09"];
edge [fontname="DejaVu Sans", fontsize=9, color="#596574", arrowsize=0.7];'''

GRAPHS = {
'usecase': '''digraph G { rankdir=LR;
guest [label="Khách",shape=plaintext,fillcolor=white];
account [label="Người dùng\ncó tài khoản",shape=plaintext,fillcolor=white];
member [label="Thành viên nhóm",shape=plaintext,fillcolor=white];
manager [label="Chủ nhóm\nQuản trị viên",shape=plaintext,fillcolor=white];
{rank=same;guest;account;member;manager;}
account -> guest [arrowhead=empty,label="kế thừa",constraint=false];
member -> account [arrowhead=empty,label="kế thừa",constraint=false];
manager -> member [arrowhead=empty,label="kế thừa",constraint=false];
subgraph cluster_app { label="Finance Tracker"; color="#D9D9D9";
node [shape=ellipse, fillcolor=white];
p [label="Quản lý thu chi\nvà danh mục"];
b [label="Ngân sách\nvà báo cáo"];
r [label="Lịch chi cá nhân"];
a [label="Tài khoản\nvà đồng bộ"];
g [label="Tạo và tham gia nhóm\nXem thông báo"];
e [label="Hóa đơn chung\nvà yêu cầu điều chỉnh"];
d [label="Số dư và hoàn trả"];
m [label="Quản lý nhóm\nvà thành viên"];
}
guest -> p [dir=none]; guest -> b [dir=none]; guest -> r [dir=none];
account -> a [dir=none]; account -> g [dir=none]; member -> e [dir=none]; member -> d [dir=none]; manager -> m [dir=none];
}''',
'architecture': '''digraph G {rankdir=TB;newrank=true;
subgraph cluster_android { label="Android Flutter"; color="#D9D9D9";
ui [label="Giao diện và điều hướng\nRiverpod · go_router",fillcolor="#EAF0F7"];
domain [label="Workspace và nghiệp vụ\nthu chi · ngân sách · báo cáo"];
local [label="Drift SQLite\nDữ liệu cá nhân · outbox · cache",shape=cylinder];
sync [label="Đồng bộ\npush · pull · reconcile"];
network [label="Dio và phiên tài khoản\ntoken · device ID · xử lý lỗi"];
ui -> domain; domain -> local [dir=both]; domain -> sync; sync -> network [dir=both]; ui -> network [label="nghiệp vụ nhóm",constraint=false];
}
subgraph cluster_server {label="Máy chủ"; color="#D9D9D9";
api [label="Spring Boot API\nController · Security",fillcolor="#EAF0F7"];
uc [label="Use case\nkiểm tra quyền · nghiệp vụ · transaction"];
repo [label="JPA Repository"];
db [label="PostgreSQL\nbảng · ràng buộc · trigger · view",shape=cylinder];
api -> uc -> repo -> db;
}
{rank=same;ui;api;}
{rank=same;domain;uc;}
{rank=same;local;sync;repo;}
{rank=same;network;db;}
ui -> api [style=invis,weight=10];
network -> api [dir=both,label="HTTP JSON",constraint=false];
}''',
'sync': '''digraph G {rankdir=TB;
u [label="Người dùng\nsửa dữ liệu cá nhân"];
t [label="Transaction cục bộ\nDữ liệu + outbox",fillcolor="#EAF0F7"];
ui [label="Cập nhật màn hình\nĐã lưu trên thiết bị"];
q [label="Có phiên\nvà kết nối?",shape=diamond,style=filled];
wait [label="Giữ hàng đợi\nChờ lần tiếp theo"];
push [label="Đẩy thay đổi\nGiữ khóa chống lặp"];
pull [label="Tải theo cursor\nÁp dụng phiên bản"];
save [label="Lưu dữ liệu\nvà cursor"];
err [label="Lỗi nghiệp vụ\nCần xử lý"];
u -> t -> ui -> q; q -> wait [label="Không"]; q -> push [label="Có"];
push -> pull [label="thành công"]; push -> wait [label="lỗi mạng"]; push -> err [label="bị từ chối"]; pull -> save;
{rank=same;u;t;ui;}
{rank=same;wait;q;push;}
{rank=same;err;pull;save;}
}''',
'erd_personal': '''digraph G {rankdir=LR;
u [label="tblUser\nPK id"];
c [label="tblCategory\nPK id\nFK tblUserid"];
b [label="tblSpendingBucket\nPK id\nFK tblUserid"];
bc [label="tblBucketCategory\nPK FK bucket + category"];
e [label="tblEntry\nPK id\nFK user, category\nFK bucket, expenseSplit"];
p [label="tblPersonalEntry\nPK FK tblEntryid\namount, occurredAt"];
s [label="tblExpenseSplit\nPK id\nFK expense, user"];
u -> c [label="1 : N"]; u -> b [label="1 : N"]; u -> e [label="1 : N"];
b -> bc [label="1 : N"]; c -> bc [label="1 : N"]; c -> e [label="1 : N"];
b -> e [label="0..1 : N"]; e -> p [label="1 : 0..1"]; s -> e [label="0..1 : 0..1"];
}''',
'erd_group': '''digraph G {rankdir=LR;
u [label="tblUser\nPK id"];
gm [label="tblGroupMember\nPK id\nFK group, user"];
g [label="tblGroup\nPK id"];
e [label="tblGroupExpense\nPK id\nFK group, payer, creator"];
s [label="tblExpenseSplit\nPK id\nFK expense, user"];
c [label="tblCorrectionRequest\nPK id\nFK expense"];
cp [label="tblCorrectionParticipant\nPK id\nFK request, user"];
r [label="tblRepayment\nPK id\nFK group, fromUser, toUser"];
rv [label="tblRepaymentReversal\nPK id\nFK repayment"];
u -> gm [label="1 : N"]; g -> gm [label="1 : N"]; g -> e [label="1 : N"]; e -> s [label="1 : N"]; e -> c [label="1 : N"]; c -> cp [label="1 : N"]; g -> r [label="1 : N"]; r -> rv [label="1 : N"];
}''',
'personal_flow': '''digraph G {rankdir=TB;
start [label="Mở biểu mẫu",shape=oval];
input [label="Nhập loại, tiền\ndanh mục, thời điểm"];
valid [label="Hợp lệ?",shape=diamond,style=filled];
error [label="Báo lỗi\nGiữ dữ liệu nhập"];
bucket [label="Khoản chi: xác định\nngân sách phù hợp"];
save [label="Lưu transaction\nGiao dịch + outbox",fillcolor="#EAF0F7"];
done [label="Hiển thị kết quả\nĐồng bộ khi có thể",shape=oval];
start -> input -> valid; valid -> error [label="Không"]; error -> input; valid -> bucket [label="Có"]; bucket -> save -> done;
{rank=same;start;input;valid;}
{rank=same;error;bucket;save;done;}
}''',
'group_flow': '''digraph G {rankdir=TB;
form [label="Nhập hóa đơn\nvà người tham gia"];
preview [label="Xem trước\nchia đều / chính xác"];
send [label="Gửi yêu cầu\nIdempotency-Key"];
check [label="Quyền và\ndữ liệu hợp lệ?",shape=diamond,style=filled];
err [label="Trả mã lỗi\nSửa hoặc tải lại"];
save [label="Transaction máy chủ\nHóa đơn + phần chia",fillcolor="#EAF0F7"];
result [label="Trả kết quả\nTải phần chi cá nhân"];
form -> preview -> send -> check; check -> err [label="Không"]; check -> save [label="Có"]; save -> result;
{rank=same;form;preview;send;}
{rank=same;check;save;result;}
}''',
'navigation': '''digraph G {rankdir=TB;
welcome [label="Welcome\nKhách / Đăng nhập / Đăng ký"];
app [label="Ứng dụng chính",fillcolor="#EAF0F7"];
welcome -> app;
home [label="Home\nTổng quan"];
b [label="Buckets\nNgân sách"];
h [label="History\nLịch sử"];
g [label="Groups\nNhóm"];
r [label="Reports\nBáo cáo"];
{rank=same;home;b;h;g;r;}
app -> home;app -> b;app -> h;app -> g;app -> r;
entry [label="Thêm / Chi tiết\ngiao dịch cá nhân"];
bd [label="Tạo / Chi tiết\nngân sách"];
gd [label="Hóa đơn · Số dư\nHoạt động · Thành viên"];
account [label="Account\nPhiên và đồng bộ"];
noti [label="Notifications\nThông báo"];
home -> entry;h -> entry;b -> bd;g -> gd;
app -> account [style=dashed];app -> noti [style=dashed];
}'''
}

for key, graph in GRAPHS.items():
    graph = graph.replace('digraph G {', 'digraph G {' + COMMON, 1)
    dot = WORK / (key + '.dot')
    dot.write_text(graph, encoding='utf-8')
    subprocess.run(['/usr/bin/dot', '-Tpng', str(dot), '-o', str(WORK / (key + '.png'))], check=True)

doc = Document()
sec = doc.sections[0]
sec.page_width, sec.page_height = Cm(21), Cm(29.7)
sec.top_margin, sec.bottom_margin = Cm(1.8), Cm(1.7)
sec.left_margin, sec.right_margin = Cm(2.4), Cm(1.9)
sec.footer_distance = Cm(0.7)
normal = doc.styles['Normal']
normal.font.name = 'Times New Roman'
normal.font.size = Pt(12)
normal.paragraph_format.line_spacing = 1.12
normal.paragraph_format.space_after = Pt(6)
normal.paragraph_format.widow_control = True
for name, size in [('Title', 23), ('Heading 1', 16), ('Heading 2', 13.5), ('Heading 3', 12.5)]:
    sty = doc.styles[name]
    sty.font.name = 'Times New Roman'
    sty.font.size = Pt(size)
    sty.font.color.rgb = RGBColor(0, 0, 0)
    sty.font.bold = True
    sty.paragraph_format.space_before = Pt(9 if name != 'Title' else 0)
    sty.paragraph_format.space_after = Pt(7)
    sty.paragraph_format.keep_with_next = True
    sty.paragraph_format.line_spacing = 1.05
    rpr = sty.element.get_or_add_rPr()
    rf = rpr.find(qn('w:rFonts'))
    if rf is None:
        rf = OxmlElement('w:rFonts'); rpr.append(rf)
    for a in ('ascii', 'hAnsi', 'cs', 'eastAsia'):
        rf.set(qn('w:' + a), 'Times New Roman')
    c = rpr.find(qn('w:color'))
    if c is not None:
        for attr in ('themeColor', 'themeShade', 'themeTint'):
            c.attrib.pop(qn('w:' + attr), None)

doc.core_properties.title = 'Báo cáo bài tập nhóm Finance Tracker'
doc.core_properties.subject = 'Phân tích thiết kế hệ thống và kết quả từng thành viên'
doc.core_properties.author = 'Đỗ Thiện Minh; Trần Đình Hiếu; Nguyễn Công Hoàng'

footer = sec.footer.paragraphs[0]
footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
for text in ['Trang ', 'PAGE', ' / ', 'NUMPAGES']:
    if text in ('PAGE', 'NUMPAGES'):
        field = OxmlElement('w:fldSimple'); field.set(qn('w:instr'), text)
        footer._p.append(field)
    else:
        run = footer.add_run(text); run.font.size = Pt(9)
sec.different_first_page_header_footer = True

def paragraph(text, style=None, align=None):
    p = doc.add_paragraph(style=style)
    p.add_run(text)
    if align is not None: p.alignment = align
    elif style is None: p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    return p

def table(headers, rows, widths=None, font=10.5):
    t = doc.add_table(rows=1, cols=len(headers))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    if widths is None:
        if len(headers) == 3: widths = [2.5, 6.25, 7.95]
        elif len(headers) == 2: widths = [3.2, 13.5]
        else: widths = [16.7 / len(headers)] * len(headers)
    for col, width in zip(t.columns, widths): col.width = Cm(width)
    pr = t._tbl.tblPr
    borders = OxmlElement('w:tblBorders')
    for side in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV'):
        b = OxmlElement('w:' + side)
        b.set(qn('w:val'), 'single'); b.set(qn('w:sz'), '4'); b.set(qn('w:color'), 'D9D9D9')
        borders.append(b)
    pr.append(borders)
    trpr = t.rows[0]._tr.get_or_add_trPr()
    repeat = OxmlElement('w:tblHeader'); trpr.append(repeat)
    for idx, vals in enumerate([headers] + rows):
        cells = t.rows[0].cells if idx == 0 else t.add_row().cells
        tr = cells[0]._tc.getparent()
        trp = tr.get_or_add_trPr()
        cant = OxmlElement('w:cantSplit'); trp.append(cant)
        for j, (cell, text) in enumerate(zip(cells, vals)):
            cell.width = Cm(widths[j])
            cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER
            cp = cell._tc.get_or_add_tcPr()
            margins = OxmlElement('w:tcMar')
            for name, val in [('top',80),('bottom',80),('left',95),('right',95)]:
                e=OxmlElement('w:'+name);e.set(qn('w:w'),str(val));e.set(qn('w:type'),'dxa');margins.append(e)
            cp.append(margins)
            shading = OxmlElement('w:shd')
            shading.set(qn('w:fill'), 'E7EDF4' if idx == 0 else ('F6F8FA' if idx % 2 == 0 else 'FFFFFF'))
            cp.append(shading)
            p=cell.paragraphs[0];p.paragraph_format.space_after=Pt(1);p.paragraph_format.space_before=Pt(1)
            p.paragraph_format.line_spacing=1.04
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if (len(headers)>2 and j==0 and len(text)<9) else WD_ALIGN_PARAGRAPH.LEFT
            run=p.add_run(text);run.font.name='Times New Roman';run.font.size=Pt(font);run.bold=idx==0
    p=doc.add_paragraph();p.paragraph_format.space_after=Pt(1);p.paragraph_format.space_before=Pt(0);p.paragraph_format.line_spacing=0.3
    return t

def picture(path, maxw=6.35, maxh=3.7):
    im=Image.open(path)
    ratio=im.width/im.height
    w=min(maxw,maxh*ratio)
    p=doc.add_paragraph();p.alignment=WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after=Pt(5)
    p.add_run().add_picture(str(path),width=Inches(w))

def screens(files):
    p=doc.add_paragraph();p.alignment=WD_ALIGN_PARAGRAPH.CENTER
    for i, filename in enumerate(files):
        path=ROOT/'design/screens'/filename
        # Remove the Figma frame label and blue selection boundary from the displayed reference.
        im=Image.open(path).convert('RGB')
        im=im.crop((8,28,im.width-8,im.height-9))
        dest=WORK/filename
        im.save(dest)
        h=4.85; w=h*im.width/im.height
        p.add_run().add_picture(str(dest),height=Inches(h))
        if i+1<len(files): p.add_run('        ')

# Cover page.
p=paragraph('TRƯỜNG ................................................................',align=WD_ALIGN_PARAGRAPH.CENTER)
p.paragraph_format.space_after=Pt(12)
paragraph('KHOA ......................................................................',align=WD_ALIGN_PARAGRAPH.CENTER)
p=paragraph('BÁO CÁO BÀI TẬP NHÓM',style='Title',align=WD_ALIGN_PARAGRAPH.CENTER)
p.paragraph_format.space_before=Pt(30)
paragraph('HỌC PHẦN PHÁT TRIỂN ỨNG DỤNG DI ĐỘNG',align=WD_ALIGN_PARAGRAPH.CENTER)
p=paragraph('Finance Tracker',style='Title',align=WD_ALIGN_PARAGRAPH.CENTER)
p.paragraph_format.space_before=Pt(15)
paragraph('Ứng dụng quản lý thu chi cá nhân và chi tiêu nhóm',align=WD_ALIGN_PARAGRAPH.CENTER)
paragraph('Lớp ...................................     Nhóm ...................................',align=WD_ALIGN_PARAGRAPH.LEFT)
paragraph('Giảng viên hướng dẫn .....................................................................',align=WD_ALIGN_PARAGRAPH.LEFT)
paragraph('Phân công công việc',style='Heading 2')
table(['Họ và tên','Phần việc chung','Công việc cá nhân','Đóng góp'],[
['Đỗ Thiện Minh','Phân tích yêu cầu và thiết kế hệ thống','Viết đặc tả; phát triển Flutter, xử lý logic ứng dụng và tích hợp API.','40%'],
['Trần Đình Hiếu','Phân tích yêu cầu và thiết kế hệ thống','Thiết kế cơ sở dữ liệu; xây dựng backend, API và nghiệp vụ máy chủ.','30%'],
['Nguyễn Công Hoàng','Phân tích yêu cầu và thiết kế hệ thống','Thiết kế giao diện, thành phần và luồng tương tác.','30%'],
['Tổng cộng','','','100%']],widths=[3.3,4.1,7.3,2.0],font=10.5)
paragraph('MSSV Đỗ Thiện Minh ........................................................................',align=WD_ALIGN_PARAGRAPH.LEFT)
paragraph('MSSV Trần Đình Hiếu ......................................................................',align=WD_ALIGN_PARAGRAPH.LEFT)
paragraph('MSSV Nguyễn Công Hoàng ..............................................................',align=WD_ALIGN_PARAGRAPH.LEFT)
paragraph('Ngày nộp ............ / ............ / ................',align=WD_ALIGN_PARAGRAPH.CENTER)

src=(ROOT/'docs/report/bao_cao.md').read_text(encoding='utf-8')
pages=src.split('::: page')
contents=[]
for page_idx, block in enumerate(pages,start=2):
    heads=re.findall(r'^#{1,2} (.+)$',block,re.M)
    for title in heads:
        if title in ('Cấu trúc báo cáo','Phạm vi sản phẩm'): continue
        if title.startswith(('Phần ','1 ','2 ','3 ','4 ','5 ','6 ','7 ','8 ','9 ','10 ','11 Đ','12 Tr','13 Ng','14 ','15 ')):
            if title.startswith(('Phần ', '1 Lý', '2 Tham', '3 Yêu', '4 Yêu', '5 Biểu', '6 Kiến', '7 Thiết', '8 Thiết', '9 Lưu', '10 Nội', '11 Đỗ', '12 Trần', '13 Nguyễn', '14 Kết', '15 Triển')):
                contents.append((title,page_idx))

for block in pages:
    doc.add_page_break()
    lines=block.strip().splitlines()
    i=0
    while i<len(lines):
        line=lines[i].strip()
        if not line:
            i+=1;continue
        if line.startswith('#'):
            n=len(line)-len(line.lstrip('#'))
            paragraph(line[n:].strip(),style=f'Heading {min(n,3)}')
        elif line=='@contents':
            for title,pg in contents:
                if title=='Tổng quan báo cáo': continue
                p=doc.add_paragraph();p.paragraph_format.line_spacing=1.0;p.paragraph_format.space_after=Pt(3)
                p.paragraph_format.tab_stops.add_tab_stop(Cm(16),WD_ALIGN_PARAGRAPH.RIGHT)
                run=p.add_run(title+'\t'+str(pg));run.font.size=Pt(10.5)
        elif line.startswith('@diagram '):
            _,key,w=line.split()
            heights={'usecase':4.0,'architecture':3.4,'sync':2.25,'erd_personal':2.1,'erd_group':2.1,'personal_flow':2.25,'group_flow':2.1,'navigation':2.45}
            picture(WORK/(key+'.png'),float(w),heights[key])
        elif line.startswith('@screens '):
            screens(line.split(' ',1)[1].split('|'))
        elif line.startswith('|'):
            rows=[]
            while i<len(lines) and lines[i].strip().startswith('|'):
                cells=[c.strip() for c in lines[i].strip().strip('|').split('|')]
                if not all(re.fullmatch(r'[:\- ]+',c) for c in cells): rows.append(cells)
                i+=1
            headers=rows.pop(0)
            widths=None
            if headers[0]=='Mã': widths=[1.35,7.7,7.65] if headers[1]=='Các bước chính' else [1.35,3.6,11.75]
            elif headers[0]=='Bảng': widths=[4.1,6.7,5.9]
            elif headers[0]=='Nhóm API': widths=[2.8,7.1,6.8]
            table(headers,rows,widths)
            continue
        elif line.startswith('- '):
            p=paragraph('• '+line[2:]);p.paragraph_format.left_indent=Cm(0.25);p.paragraph_format.first_line_indent=Cm(-0.25)
        else:
            paragraph(line)
        i+=1

# Remove border and theme-font residue inherited from Word's default styles.
for tree in (doc.styles.element, doc.element):
    for border in list(tree.iter(qn('w:pBdr'))):
        border.getparent().remove(border)
    for rf in tree.iter(qn('w:rFonts')):
        for key in list(rf.attrib):
            if 'theme' in key.lower(): del rf.attrib[key]
doc.save(OUT)
print(f'Created {OUT}')
print(f'Planned pages: {len(pages)+1}')
print(f'Words: {len(src.split())}')
