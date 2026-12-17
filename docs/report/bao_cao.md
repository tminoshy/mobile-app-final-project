# Tổng quan báo cáo

Đề tài Finance Tracker xây dựng ứng dụng Android phục vụ ghi chép thu chi cá nhân, theo dõi ngân sách tháng và quản lý các khoản chi chung. Người dùng có thể bắt đầu bằng chế độ khách, lưu dữ liệu trên điện thoại, sau đó đăng ký hoặc đăng nhập để đồng bộ. Với chi tiêu nhóm, máy chủ quản lý hóa đơn, phần chia, số dư và quy trình xác nhận hoàn trả.

Báo cáo trình bày phần phân tích và thiết kế chung, sau đó mô tả kết quả theo phạm vi công việc của từng thành viên. Đỗ Thiện Minh phụ trách đặc tả và phát triển Flutter với tỷ lệ đóng góp 40%; Trần Đình Hiếu phụ trách backend và cơ sở dữ liệu với tỷ lệ 30%; Nguyễn Công Hoàng phụ trách thiết kế giao diện với tỷ lệ 30%.

## Cấu trúc báo cáo

@contents

## Phạm vi sản phẩm

Phiên bản hiện tại hướng tới Android và sử dụng giao diện tiếng Anh. Chức năng cá nhân hoạt động ngoại tuyến; thao tác thay đổi dữ liệu nhóm cần tài khoản và kết nối máy chủ. Ứng dụng ghi nhận việc hoàn trả giữa các thành viên, chưa thực hiện chuyển tiền qua ngân hàng hoặc ví điện tử.

::: page
# Phần 1 Công việc chung của nhóm
## 1 Lý do lựa chọn đề tài

Một người có thể vừa quản lý chi tiêu của bản thân, vừa tham gia các khoản chi chung như tiền nhà, ăn uống hoặc du lịch. Nếu chỉ ghi lại người thanh toán, tổng chi tiêu cá nhân dễ bị tính thành toàn bộ hóa đơn dù người đó chỉ chịu một phần. Nếu chỉ ghi lại phần phải trả, nhóm lại thiếu thông tin về người đã ứng tiền và các khoản cần hoàn trả.

Nhóm lựa chọn Finance Tracker để xử lý hai nhu cầu này trong cùng hệ thống. Sổ cá nhân lưu khoản thu, khoản chi và phần chi phí của chính người dùng; sổ nhóm lưu hóa đơn gốc, người thanh toán, người tham gia và phần chia. Khi dữ liệu nhóm thay đổi hợp lệ, phần chi tương ứng được cập nhật sang dữ liệu cá nhân qua đồng bộ.

Ứng dụng cũng cần phù hợp với tình huống mất mạng khi đang ghi chép. Vì vậy, dữ liệu cá nhân được lưu trước trên thiết bị, còn máy chủ giữ vai trò quyết định đối với các nghiệp vụ có nhiều thành viên cùng tham gia.

## 2 Tham khảo ứng dụng tương tự

| Ứng dụng | Điểm mạnh tham khảo | Nhận xét đối với phạm vi đề tài |
| --- | --- | --- |
| Money Lover | Ghi giao dịch theo danh mục, lập ngân sách và xem báo cáo chi tiêu [1]. | Có phạm vi tài chính cá nhân rộng. Nhóm chỉ tập trung sổ thu chi, ngân sách và liên kết phần chi nhóm. |
| Splitwise | Theo dõi chi phí chung, chia hóa đơn và số dư cần hoàn trả [2]. | Có nhiều cách chia, nhiều nền tảng và các chức năng nâng cao. Phiên bản của nhóm giới hạn ở chia đều và chia số tiền cụ thể. |
| Finance Tracker | Kết hợp sổ cá nhân ngoại tuyến với hóa đơn và công nợ nhóm. | Chỉ triển khai Android; đồng bộ tiền tệ và lịch định kỳ còn giới hạn, được trình bày trong mục 9. |

Điểm nhóm tập trung là giữ mối liên hệ giữa hóa đơn chung và phần chi cá nhân, đồng thời kiểm soát việc sửa số tiền đã ảnh hưởng đến thành viên khác. Đây là định hướng triển khai của đề tài; nhóm không xem các chức năng này là phát minh mới so với những sản phẩm trên thị trường.

::: page
# 3 Yêu cầu chức năng

Đối tượng sử dụng gồm khách, người dùng có tài khoản và các thành viên có vai trò khác nhau trong nhóm. Chủ nhóm và quản trị viên cũng là người dùng thông thường, đồng thời có thêm quyền quản lý theo quy tắc của máy chủ.

| Mã | Nhóm chức năng | Yêu cầu chính |
| --- | --- | --- |
| F01 | Chế độ khách | Ghi chép cá nhân, quản lý danh mục, ngân sách và xem báo cáo khi chưa đăng nhập. |
| F02 | Tài khoản | Đăng ký, đăng nhập, làm mới phiên, cập nhật thông tin và đăng xuất. |
| F03 | Thu chi cá nhân | Thêm, sửa, xóa khoản thu hoặc chi; nhập số tiền, tên, thời điểm, danh mục và ghi chú. |
| F04 | Lịch sử và tìm kiếm | Tra cứu theo nội dung, loại giao dịch, danh mục và khoảng thời gian. |
| F05 | Danh mục | Tạo, đổi tên và xóa danh mục; xử lý các giao dịch tham chiếu khi thay đổi danh mục. |
| F06 | Ngân sách tháng | Đặt mục tiêu, chọn danh mục liên quan, tổng hợp mức sử dụng và cảnh báo theo ngưỡng. |
| F07 | Báo cáo | Tổng hợp thu chi theo tháng, theo danh mục và so sánh các tháng trong cùng tiền tệ. |
| F08 | Đồng bộ | Đẩy thay đổi cục bộ, tải thay đổi từ máy chủ và xử lý dữ liệu khách khi đăng nhập. |
| F09 | Nhóm và thành viên | Tạo nhóm, tham gia bằng mã mời, xem thành viên và quản lý vai trò theo quyền. |
| F10 | Hóa đơn chung | Ghi người thanh toán, người tham gia; xem trước và lưu kết quả chia đều hoặc chia chính xác. |
| F11 | Điều chỉnh hóa đơn | Gửi yêu cầu sửa hoặc hủy; theo dõi phê duyệt và lịch sử thay đổi. |
| F12 | Hoàn trả | Xem số dư, ghi nhận hoàn trả, xác nhận hoặc từ chối và xử lý yêu cầu đảo hoàn trả. |
| F13 | Thông báo | Xem thông báo nhóm, đánh dấu đã đọc và nhận cảnh báo ngân sách cục bộ. |
| F14 | Chi định kỳ | Lưu lịch chi hằng tháng trên thiết bị; xem, tạm dừng, tiếp tục và xử lý kỳ đến hạn khi ứng dụng chạy. |

Đầu ra quan trọng của hệ thống là số liệu có thể đối chiếu: tổng phần chia bằng tổng hóa đơn; tổng chi cá nhân chỉ bao gồm phần chi của người đó; khoản hoàn trả làm thay đổi công nợ và không tạo thêm chi tiêu tiêu dùng.

::: page
# 4 Yêu cầu phi chức năng và nghiệp vụ
## 4 1 Yêu cầu phi chức năng

| Nhóm yêu cầu | Cách đáp ứng trong thiết kế | Phạm vi đánh giá |
| --- | --- | --- |
| Khả dụng ngoại tuyến | Lưu sổ cá nhân trong SQLite, cập nhật màn hình từ dữ liệu trên thiết bị. | Kiểm tra ghi chép, đóng và mở lại kho dữ liệu. |
| Toàn vẹn | Lưu giao dịch cùng hàng đợi đồng bộ trong transaction; máy chủ kiểm tra khóa và tổng phần chia. | Kiểm thử hoàn tác và các ràng buộc nghiệp vụ. |
| Bảo vệ truy cập | Phiên xác thực bằng token; lưu thông tin phiên trong secure storage; kiểm tra quyền ở backend. | Cần kiểm tra cả truy cập tài khoản và vai trò nhóm. |
| Khả năng phục hồi | Giữ dữ liệu chờ gửi khi mất mạng; dùng khóa chống lặp cho thao tác có thể thử lại. | Kiểm tra gửi lại sau lỗi và không tạo giao dịch trùng. |
| Dễ sử dụng | Năm tab chính, biểu mẫu thống nhất, trạng thái lỗi và rỗng có hướng xử lý. | Đối chiếu thiết kế và kiểm thử trên thiết bị. |
| Khả năng bảo trì | Tổ chức mã theo chức năng; tách lớp lưu trữ, mạng và nghiệp vụ dùng chung. | Xem xét cấu trúc mã và kiểm thử độc lập logic. |

Chưa có phép đo tải đồng thời hoặc chỉ tiêu thời gian đáp ứng được chứng minh. Nhóm không kết luận hệ thống đã đáp ứng quy mô triển khai thương mại chỉ từ kết quả chạy trên môi trường phát triển.

## 4 2 Quy tắc nghiệp vụ chính

- Số tiền giao dịch và mục tiêu ngân sách phải lớn hơn 0. Các phép tính tiền dùng biểu diễn chính xác theo đơn vị lưu trữ, tránh cộng trừ trực tiếp bằng số thực nhị phân.
- Khoản thu không sử dụng ngân sách chi. Khoản chi chỉ tự chọn ngân sách khi có một kết quả phù hợp; nhiều kết quả cần người dùng lựa chọn.
- Danh mục hệ thống Uncategorized là điểm nhận dự phòng. Khi xóa danh mục đang được sử dụng phải xử lý lại các tham chiếu.
- Tổng phần chia phải bằng tổng hóa đơn. Một hóa đơn lưu một người thanh toán; chỉ các phần chia hợp lệ mới được chấp nhận.
- Dữ liệu cá nhân phát sinh từ hóa đơn nhóm không được sửa số tiền như khoản chi thông thường. Thay đổi phải đi qua nghiệp vụ nhóm.
- Thống kê không quy đổi tỷ giá và không cộng chung các loại tiền. Đóng nhóm cần thỏa mãn điều kiện công nợ và các công việc chờ mà backend đang kiểm tra.

::: page
# 5 Biểu đồ Use Case tổng quát

@diagram usecase 5.65

Hình 1 mô tả các nhóm ca sử dụng chính. Mũi tên tam giác biểu diễn quan hệ kế thừa tác nhân: người dùng có tài khoản sử dụng được các chức năng cá nhân của khách; chủ nhóm và quản trị viên có các khả năng của thành viên nhóm trong phạm vi quyền được cấp.

| Tác nhân | Phạm vi tương tác |
| --- | --- |
| Khách | Ghi thu chi, danh mục, ngân sách, báo cáo và lịch chi cá nhân trên thiết bị. |
| Người dùng có tài khoản | Sử dụng chức năng cá nhân, đồng bộ, tạo hoặc tham gia nhóm và xem thông báo. |
| Thành viên nhóm | Xem hóa đơn, phần chia, số dư; thực hiện yêu cầu điều chỉnh và hoàn trả theo quyền. |
| Chủ nhóm hoặc quản trị viên | Quản lý nhóm và thành viên theo vai trò. Chuyển quyền sở hữu và đóng nhóm thuộc quyền của chủ nhóm. |

Các nhánh giao diện chỉ hỗ trợ người dùng nhận biết quyền hiện tại. Backend vẫn phải kiểm tra lại quyền ở từng yêu cầu vì thành viên có thể đã rời nhóm hoặc nhóm đã đóng từ một thiết bị khác.

::: page
# 6 Kiến trúc và lựa chọn công nghệ

@diagram architecture 5.9

Hình 2 thể hiện luồng dữ liệu giữa ứng dụng và máy chủ. Phần cá nhân lấy dữ liệu từ kho cục bộ; phần nhóm gọi API và lưu bộ nhớ đệm để hỗ trợ việc đọc lại. Bản ghi trong cache không thay thế quyền ghi hoặc kết quả nghiệp vụ của máy chủ.

| Thành phần | Công nghệ sử dụng | Lý do lựa chọn |
| --- | --- | --- |
| Ứng dụng | Flutter và Dart | Xây dựng giao diện Android và dùng chung logic kiểm tra dữ liệu giữa các màn hình. |
| Trạng thái và điều hướng | flutter_riverpod, go_router | Quản lý phiên, dữ liệu và chuyển màn hình theo cấu trúc ứng dụng. |
| Lưu trên thiết bị | Drift, SQLite | Hỗ trợ lưu bền vững, transaction và chế độ khách ngoại tuyến. |
| Mạng và phiên | Dio, flutter_secure_storage | Tập trung xử lý token, lỗi API và thông tin định danh thiết bị. |
| Máy chủ | Java 21, Spring Boot, Spring Security, JPA | Tổ chức API, kiểm tra quyền, thực thi nghiệp vụ và truy cập dữ liệu. |
| Cơ sở dữ liệu | PostgreSQL, Flyway | Quản lý quan hệ, ràng buộc dữ liệu và khởi tạo schema có phiên bản. |
| Môi trường chạy | Docker Compose | Tách dịch vụ API và PostgreSQL, hỗ trợ khởi động môi trường demo. |

Kiến trúc này ưu tiên tốc độ thao tác cá nhân và tính nhất quán của dữ liệu nhóm. Đổi lại, đồng bộ trở thành phần phức tạp, cần xử lý gửi lặp, xung đột phiên bản và chuyển đổi giữa dữ liệu khách với tài khoản.

::: page
# 7 Thiết kế đồng bộ dữ liệu

@diagram sync 5.6

Hình 3 mô tả quá trình lưu và đồng bộ sổ cá nhân. Outbox là hàng đợi bền vững chứa thao tác chưa được máy chủ chấp nhận. Thay đổi dữ liệu và cập nhật outbox được ghi trong cùng một transaction để tránh trạng thái đã sửa trên màn hình nhưng không còn thao tác cần gửi.

## 7 1 Đẩy và tải thay đổi

Sau khi đăng nhập, ứng dụng đẩy các thay đổi đang chờ, rồi tải các thay đổi của máy chủ theo cursor. Khi gửi lại cùng một thao tác, ứng dụng giữ Idempotency-Key để máy chủ nhận diện yêu cầu lặp. Cursor được lưu cùng dữ liệu đã áp dụng của từng trang; nếu cursor hết hạn, ứng dụng có thể tải lại từ đầu.

Mỗi bản ghi có phiên bản. Khi máy chủ đã có dữ liệu mới hơn, quy tắc đồng bộ ưu tiên dữ liệu trực tuyến và tải lại kết quả có thẩm quyền. Lỗi nghiệp vụ không được coi là đã lưu thành công trên máy chủ; bản ghi lỗi được giữ để người dùng xử lý trong phần tài khoản.

## 7 2 Đăng nhập và đăng xuất

Nếu thiết bị đang có dữ liệu khách, đăng nhập cung cấp hai lựa chọn: hợp nhất dữ liệu hoặc dùng dữ liệu trực tuyến. Việc thay thế dữ liệu khách chỉ được hoàn tất sau khi tải dữ liệu trực tuyến thành công. Đăng ký mới sử dụng luồng đưa dữ liệu khách vào tài khoản.

Khi đăng xuất, ứng dụng thử đồng bộ và cảnh báo nếu còn thay đổi chưa gửi. Sau khi đăng xuất được thực hiện, dữ liệu phiên và kho của tài khoản được xóa khỏi thiết bị, sau đó khởi tạo lại không gian khách. Đây là bước cần kiểm thử kỹ để tránh hiển thị dữ liệu của tài khoản trước cho người dùng sau.

::: page
# 8 Thiết kế cơ sở dữ liệu máy chủ
## 8 1 Các quan hệ chính

@diagram erd_personal 5.8

Hình 4 mô tả miền cá nhân và liên kết với phần chia. Một người dùng có nhiều danh mục, ngân sách và bản ghi thu chi. Ngân sách liên kết nhiều danh mục qua bảng trung gian. tblEntry chứa thông tin chung; khoản thu chi nhập trực tiếp có thông tin chi tiết trong tblPersonalEntry, còn khoản chia nhóm liên kết đến tblExpenseSplit.

@diagram erd_group 5.8

Hình 5 mô tả miền nhóm. tblGroupMember lưu quan hệ thành viên cùng vai trò và trạng thái. Một nhóm có nhiều hóa đơn, mỗi hóa đơn có nhiều phần chia. Yêu cầu điều chỉnh lưu riêng thông tin trước và sau thay đổi; phản hồi của từng người liên quan được lưu trong tblCorrectionParticipant.

Hai sơ đồ tập trung vào khóa và lực lượng quan hệ chính. Các quan hệ đến người tạo, người trả tiền và người phê duyệt được liệt kê trong từ điển bảng ở các trang tiếp theo để tránh làm sơ đồ quá dày.

::: page
# 8 2 Từ điển bảng dữ liệu

Schema máy chủ được khởi tạo bằng migration V1__init.sql. Khóa định danh chính dùng chuỗi UUID; bảng trung gian không có định danh riêng sử dụng khóa ghép. Tên camelCase trong SQL không đặt dấu nháy được PostgreSQL lưu thành chữ thường.

| Bảng | Khóa và thuộc tính tiêu biểu | Vai trò |
| --- | --- | --- |
| tblUser | PK id; email, passwordHash, displayName, timezone | Tài khoản và lựa chọn thông báo. |
| tblDevice | PK id; FK tblUserid; refreshTokenHash, lastSyncAt | Thiết bị và phiên làm việc. |
| tblCategory | PK id; FK tblUserid; name, isSystem, version | Danh mục của từng người dùng. |
| tblSpendingBucket | PK id; FK tblUserid; monthlyTarget, version | Ngân sách chi tiêu tháng. |
| tblBucketCategory | PK và FK ghép tblSpendingBucketid, tblCategoryid | Quan hệ nhiều nhiều giữa ngân sách và danh mục. |
| tblBucketAlert | PK id; FK tblSpendingBucketid; month, threshold | Chống gửi lặp cảnh báo theo tháng và ngưỡng. |
| tblEntry | PK id; FK người dùng, danh mục, ngân sách, phần chia | Bản ghi cá nhân chung và các tham chiếu. |
| tblPersonalEntry | PK đồng thời FK tblEntryid; entryType, amount, occurredAt | Chi tiết khoản thu hoặc chi nhập trực tiếp. |
| tblDeletionMarker | PK id; FK tblUserid; recordType, recordId, expiresAt | Truyền thông tin xóa sang thiết bị khác. |
| tblNotification | PK id; FK tblUserid; notificationType, payload, readAt | Thông báo của người dùng. |

## 8 3 Ràng buộc của miền cá nhân

Email và tên danh mục được kiểm tra trùng không phân biệt hoa thường trong phạm vi tương ứng. Chỉ mục duy nhất có điều kiện giới hạn tối đa một danh mục hệ thống cho mỗi người dùng; nghiệp vụ khởi tạo chịu trách nhiệm tạo danh mục mặc định.

Giá trị tiền trên máy chủ dùng DECIMAL(12,2), phù hợp với các phép cộng trừ chính xác theo hai chữ số thập phân. Khóa ngoại bảo vệ liên kết dữ liệu. Khi xóa ngân sách, tham chiếu ngân sách của bản ghi có thể được đặt về NULL; giao dịch vẫn được giữ lại để bảo toàn lịch sử.

::: page
# 8 4 Các bảng nghiệp vụ nhóm

| Bảng | Khóa và thuộc tính tiêu biểu | Vai trò |
| --- | --- | --- |
| tblGroup | PK id; FK creatorUserid; name, status, closedAt | Nhóm chi tiêu và trạng thái đóng. |
| tblGroupMember | PK id; FK tblGroupid, tblUserid; role, status, snapshotData | Thành viên, quyền và thông tin lưu lại khi rời nhóm. |
| tblInvitation | PK id; FK nhóm, người tạo; code, maxUses, expiresAt | Mã mời có giới hạn sử dụng và thời hạn. |
| tblGroupExpense | PK id; FK nhóm, người trả, người tạo; totalAmount, splitMethod, version | Hóa đơn chung và phiên bản hiện tại. |
| tblExpenseSplit | PK id; FK hóa đơn, người dùng; amount, roundingAdjustment | Phần chi của từng thành viên. |
| tblCorrectionRequest | PK id; FK hóa đơn và người dùng liên quan; baseVersion, dữ liệu cũ và mới | Yêu cầu sửa hoặc hủy hóa đơn. |
| tblCorrectionParticipant | PK id; FK yêu cầu, người dùng; previousAmount, proposedAmount, approvalStatus | Phần chia trước sau và phản hồi của từng người. |
| tblRepayment | PK id; FK nhóm, người gửi, người nhận; amount, status | Khoản hoàn trả và kết quả xác nhận. |
| tblRepaymentReversal | PK id; FK hoàn trả, người yêu cầu, người duyệt; reason, status | Yêu cầu đảo một khoản hoàn trả. |
| tblGroupActivity | PK id; FK nhóm, người thực hiện; activityType, payload | Nhật ký hoạt động nhóm. |

## 8 5 Bảo đảm toàn vẹn liên bảng

Ràng buộc duy nhất bảo vệ cặp nhóm và thành viên, cặp hóa đơn và người được chia, cũng như cặp yêu cầu điều chỉnh và người tham gia. Chỉ mục có điều kiện giới hạn tối đa một chủ nhóm và một yêu cầu điều chỉnh đang chờ trên cùng hóa đơn. Điều kiện duy nhất này không tự bảo đảm luôn tồn tại một chủ nhóm; thao tác tạo và chuyển quyền phải thực hiện đúng nghiệp vụ.

Trigger kiểm tra tổng phần chia tại thời điểm hoàn tất transaction, cho phép chèn hóa đơn và các phần chia trong cùng một lần xử lý. View vGroupBalance tổng hợp số dư từ hóa đơn, phần chia và hoàn trả đã xác nhận. Việc tính số dư từ dữ liệu gốc giúp giảm nguy cơ cập nhật lệch một trường tổng tiền lưu sẵn.

Ngoài 20 bảng miền nghiệp vụ nêu trên, schema còn có năm bảng hạ tầng: api_idempotency phục vụ chống lặp yêu cầu; personal_sync_change lưu thay đổi để đồng bộ; sync_push_job và sync_push_result lưu công việc đẩy dữ liệu cùng kết quả; auth_throttle hỗ trợ giới hạn thử xác thực. Các bảng này phục vụ vận hành API và không hiển thị như các đối tượng nghiệp vụ trên giao diện.

::: page
# 9 Lưu trữ trên thiết bị và giới hạn hiện tại
## 9 1 Mô hình lưu trữ cục bộ

SQLite được mở thông qua Drift, lưu tại tệp finance.sqlite trong thư mục hỗ trợ của ứng dụng. Phiên bản hiện tại dùng SQL tường minh: các bảng categories, buckets, entries, group_cache và notification_cache có cột id cùng payload JSON. Đây là cấu trúc lưu thực tế, khác với mô hình tách từng thuộc tính thành cột có thể áp dụng ở phiên bản mở rộng.

Outbox lưu seq và payload; deletion_markers lưu khóa nhận diện cùng nội dung đánh dấu xóa. alert_log lưu các khóa cảnh báo đã phát. sync_state lưu một hàng gồm thiết lập và bộ đếm; bucket_categories lưu cặp bucket_id và category_id. Các cập nhật được ghi trong transaction và bật chế độ WAL của SQLite.

Ứng dụng nạp dữ liệu vào WorkspaceData để xử lý lọc và tổng hợp, sau đó ghi những phần thay đổi trở lại cơ sở dữ liệu. Cách làm này đơn giản cho quy mô bài tập, nhưng khi lịch sử tăng lớn cần chuyển các phép lọc, phân trang và tổng hợp xuống truy vấn SQL để giảm bộ nhớ sử dụng.

## 9 2 Tiền tệ và lịch chi định kỳ

Ứng dụng hỗ trợ chọn VND, USD, EUR, GBP, JPY, KRW, SGD, AUD, CAD và THB. Số tiền nội bộ dùng số nguyên theo thang 1/100, kể cả VND; giao diện VND, JPY và KRW không nhận phần lẻ. Báo cáo chỉ tổng hợp một loại tiền tại một thời điểm.

Backend hiện trả mã tiền tệ USD cố định và chưa lưu tiền tệ cá nhân đầy đủ. Ứng dụng giữ mã tiền của bản ghi cá nhân bằng registry trên thiết bị; thiết bị khác có thể thấy USD đối với bản ghi không được tạo tại đó. Tiền tệ nhóm được truyền bằng dấu đánh dấu ẩn trong mô tả nhóm. Đây là giải pháp tương thích tạm thời, cần thay bằng trường tiền tệ riêng trong API và cơ sở dữ liệu.

Lịch hằng tháng nằm trong thiết lập cục bộ và được xử lý khi mở, quay lại hoặc giữ ứng dụng đang chạy. Chưa có bộ lập lịch bảo đảm thực thi khi ứng dụng đã đóng. Đăng xuất xóa lịch trên thiết bị; lịch nhóm nên được cấu hình trên một thiết bị để tránh sinh trùng từ nhiều lịch độc lập.

## 9 3 Điều kiện đóng nhóm

Backend kiểm tra số dư chưa tất toán và các hoàn trả hoặc yêu cầu đảo đang chờ. Mã nguồn hiện ghi nhận phần kiểm tra yêu cầu điều chỉnh hóa đơn đang chờ trong thao tác đóng nhóm chưa đầy đủ; cần bổ sung và kiểm thử trước khi xem điều kiện đóng nhóm là hoàn chỉnh.

::: page
# 10 Nội dung mới khó và hướng phát triển

## 10 1 Nội dung nhóm đã xử lý

Phần cần phối hợp nhiều nhất là liên kết dữ liệu cá nhân với dữ liệu nhóm. Một hóa đơn có thể ảnh hưởng đến nhiều người, nhưng mỗi người chỉ được tính phần chi của chính mình. Hệ thống tách hóa đơn gốc và phần chia, dùng đồng bộ để đưa phần chi về từng tài khoản, đồng thời hạn chế sửa trực tiếp số tiền của bản ghi được sinh từ nhóm.

Khó khăn tiếp theo là xử lý thao tác khi mạng không ổn định. Nếu người dùng lưu lại sau một lần hết thời gian chờ, máy chủ có thể đã tạo bản ghi từ lần trước. Nhóm dùng khóa chống lặp và hàng đợi bền vững để liên kết lần thử lại với thao tác ban đầu. Các thay đổi bị từ chối cần hiển thị thành trạng thái cần xử lý thay vì tiếp tục báo đã đồng bộ.

Chuyển từ chế độ khách sang tài khoản cũng có nguy cơ mất dữ liệu hoặc lẫn dữ liệu giữa hai người dùng. Giải pháp gồm lựa chọn hợp nhất, chỉ thay thế dữ liệu khách sau khi tải thành công và xóa dữ liệu phiên khi đăng xuất. Các trường hợp lỗi giữa chừng là trọng tâm kiểm thử của phần Flutter.

## 10 2 Phần cần hoàn thiện

| Mức ưu tiên | Nội dung | Kết quả mong đợi |
| --- | --- | --- |
| Cao | Bổ sung trường tiền tệ cho dữ liệu máy chủ và API. | Dữ liệu giữ đúng loại tiền trên nhiều thiết bị, bỏ dấu đánh dấu trong mô tả nhóm. |
| Cao | Hoàn thiện kiểm tra yêu cầu điều chỉnh khi đóng nhóm. | Tất cả công việc đang chờ được xử lý trước khi kết thúc nhóm. |
| Cao | Kiểm thử tương tác Android với nhiều người dùng. | Xác minh quyền, số dư và trạng thái trên các thiết bị khác nhau. |
| Trung bình | Lưu lịch định kỳ phía máy chủ hoặc triển khai bộ lập lịch phù hợp. | Quy định rõ nơi tạo kỳ, chống trùng và hoạt động khi ứng dụng đóng. |
| Trung bình | Chuẩn hóa schema cục bộ và bổ sung phân trang. | Giảm dữ liệu phải nạp khi lịch sử giao dịch tăng. |
| Sau đó | Đa ngôn ngữ, xuất dữ liệu và hoàn thiện phát hành. | Dễ sử dụng hơn và có gói cài đặt được ký đúng quy trình. |

Các chức năng mở rộng cần được đánh giá lại về phạm vi và kiểm thử. Ví dụ, quy đổi tiền tệ phải xác định nguồn tỷ giá và thời điểm quy đổi; tích hợp thanh toán phải có xác nhận từ nhà cung cấp thay vì suy ra từ thao tác ghi nhận hoàn trả.

::: page
# Phần 2 Kết quả từng thành viên
## 11 Đỗ Thiện Minh 40 phần trăm
### 11 1 Phạm vi và đặc tả chức năng

Đỗ Thiện Minh phụ trách viết đặc tả yêu cầu và phát triển ứng dụng Flutter. Phạm vi gồm sổ thu chi cá nhân, tích hợp ngân sách và báo cáo, phiên tài khoản, lưu trữ cục bộ, đồng bộ và kết nối các màn hình nghiệp vụ nhóm với API. Thiết kế giao diện được phối hợp với Nguyễn Công Hoàng; hợp đồng dữ liệu được phối hợp với Trần Đình Hiếu.

Đặc tả xác định tác nhân, dữ liệu nhập, điều kiện trước, luồng thành công, nhánh lỗi và trạng thái dữ liệu sau mỗi thao tác. Hai điểm được làm rõ là ranh giới dữ liệu cá nhân với dữ liệu nhóm và hành vi ứng dụng khi không có mạng.

### 11 2 Ca sử dụng thêm giao dịch cá nhân

| Thuộc tính | Nội dung |
| --- | --- |
| Mã ca sử dụng | UC01 Thêm khoản thu hoặc chi cá nhân. |
| Tác nhân | Khách hoặc người dùng đã đăng nhập. |
| Điều kiện trước | Không gian dữ liệu cục bộ đã được khởi tạo. |
| Dữ liệu nhập | Loại, số tiền, tên, thời điểm, danh mục, tiền tệ; ngân sách nếu là khoản chi; ghi chú tùy chọn. |
| Luồng chính | Mở biểu mẫu; nhập dữ liệu; kiểm tra hợp lệ; xác định ngân sách; lưu dữ liệu và thao tác chờ trong transaction; cập nhật màn hình. |
| Nhánh thay thế | Không có ngân sách phù hợp thì để trống; nhiều ngân sách phù hợp thì yêu cầu lựa chọn. Khoản thu không gắn ngân sách. |
| Nhánh lỗi | Dữ liệu không hợp lệ được báo tại biểu mẫu. Lỗi lưu cục bộ phải hoàn tác. Mất mạng giữ bản ghi đã lưu cùng thao tác chờ. |
| Điều kiện sau | Giao dịch xuất hiện trong lịch sử và tổng hợp đúng tháng, loại tiền; tài khoản trực tuyến tiếp tục đồng bộ khi có thể. |

Ví dụ, người dùng ghi một khoản ăn uống 120.000 VND. Ứng dụng lưu giá trị nội bộ 12.000.000 theo thang 1/100 và hiển thị 120.000 VND theo bộ định dạng. Khi xem báo cáo USD, khoản VND này không được cộng vào tổng USD. Quy tắc này được áp dụng thống nhất cho các phép lọc và tổng hợp.

::: page
# 11 3 Giải pháp phát triển Flutter

@diagram personal_flow 5.55

Hình 6 mô tả luồng xử lý giao dịch cá nhân. Các màn hình trong lib/features/entries sử dụng Workspace để thực hiện nghiệp vụ; lớp lưu trữ thực thi việc ghi bền vững. Riverpod truyền trạng thái phiên và dữ liệu tới giao diện, giúp màn hình hiển thị kết quả ngay sau khi transaction cục bộ hoàn tất.

Mã được tổ chức theo chức năng: auth, entries, buckets, reports, groups, group_expenses, corrections, repayments, notifications và recurring. Phần core tập trung mô hình, định dạng tiền, truy cập mạng, lưu trữ và thành phần giao diện dùng chung. Các model và SQL được viết tường minh, không phụ thuộc bước sinh mã trước khi chạy ứng dụng.

### Xử lý ngân sách

Ngân sách liên kết danh mục để đề xuất nơi ghi nhận khoản chi. Với giao dịch có sẵn, ứng dụng phải giữ đúng lựa chọn người dùng và tháng của giao dịch. Thay đổi danh mục hoặc chỉnh ngân sách cần sửa các tham chiếu liên quan; trường hợp không thể chọn duy nhất một ngân sách phải được xử lý rõ ràng, tránh tự gán tùy ý.

Mức sử dụng được tính bằng tổng chi hợp lệ của ngân sách trong tháng chia cho mục tiêu. Cảnh báo sử dụng các ngưỡng 80% và 100% cùng khóa tháng để chống phát lặp. Màu và nhãn trạng thái phân biệt còn trong hạn mức, gần hạn mức và vượt mục tiêu; báo cáo không xem mọi trường hợp đạt đúng 100% là đã vượt.

### Bảo vệ dữ liệu và khả năng bảo trì

Giao dịch được sinh từ phần chia nhóm có dấu nhận diện riêng. Ứng dụng hạn chế sửa các trường do máy chủ quyết định và điều hướng người dùng tới hóa đơn nhóm khi cần thay đổi. Logic tính tiền, danh mục, ngân sách và đồng bộ được tách khỏi màn hình để có thể kiểm thử mà không cần thực hiện toàn bộ luồng giao diện.

::: page
# 11 4 Phiên tài khoản đồng bộ và chi định kỳ
### Ca sử dụng đăng nhập khi đang có dữ liệu khách

Người dùng nhập thông tin đăng nhập. Khi xác thực thành công, ứng dụng xem xét dữ liệu khách và số liệu trực tuyến để mở màn hình lựa chọn dữ liệu. Với lựa chọn hợp nhất, dữ liệu khách được gửi bằng yêu cầu reconcile; các mã danh mục được ánh xạ lại theo kết quả máy chủ. Với lựa chọn dùng dữ liệu trực tuyến, ứng dụng yêu cầu xác nhận rồi tải dữ liệu trước khi hoàn tất thay thế.

Nếu mạng lỗi hoặc phiên hết hạn trong quá trình xử lý, dữ liệu khách phải còn để thử lại. Khóa chống lặp của cùng lần hợp nhất được giữ nguyên. Các trường hợp đăng nhập liên tiếp, đăng ký thất bại và quay về màn hình lựa chọn cũng cần bảo toàn đúng chủ sở hữu của không gian dữ liệu.

### Lịch chi hằng tháng

Người dùng bật Repeat every month khi thêm khoản chi, sau đó quản lý lịch trong màn hình Monthly expenses hoặc màn hình lịch của nhóm. Một lịch ghi ngày mong muốn trong tháng, thời điểm tiếp theo và trạng thái hoạt động. Khi tháng không có ngày đó, kỳ được đặt vào ngày cuối tháng; các tháng sau khôi phục ngày mong muốn ban đầu.

Ví dụ, lịch ngày 31 sinh kỳ vào cuối tháng 2, rồi trở lại ngày 31 trong tháng 3. Khi ứng dụng mở lại sau nhiều tháng, bộ xử lý có thể tạo các kỳ còn thiếu. Kỳ nhóm gọi API với khóa chống lặp được lưu trước khi gửi. Tiếp tục một lịch đã tạm dừng bắt đầu từ kỳ tương lai theo quy tắc hiện tại, không mặc nhiên tạo lại các kỳ trong thời gian dừng.

### Kết quả và vấn đề khó

Phần Flutter đã triển khai đường đi từ lưu cục bộ đến tích hợp API, cùng các màn hình cá nhân và nhóm. Các tình huống khó gồm giữ đúng tiền tệ khi tải dữ liệu, sửa lịch có tham chiếu danh mục hoặc ngân sách đã thay đổi, dừng lịch khi nhóm chỉ còn quyền đọc và tránh hiển thị dữ liệu của phiên trước.

Hướng phát triển là đưa tiền tệ và lịch định kỳ vào hợp đồng máy chủ đầy đủ, cải thiện xử lý dữ liệu lớn và kiểm tra phục hồi sau khi tiến trình ứng dụng bị hệ điều hành kết thúc. Việc chuyển lịch lên máy chủ cần một định danh kỳ thống nhất để tránh cùng kỳ được sinh từ nhiều thiết bị.

::: page
# 11 5 Giao diện và minh chứng phần ứng dụng

@screens S05a.png|S03a.png

Hình 7 và Hình 8 là thiết kế tham chiếu của biểu mẫu thêm khoản chi và màn hình chọn dữ liệu sau đăng nhập. Hình được lấy từ bộ thiết kế trong dự án; đây không phải ảnh chụp xác nhận kiểm thử của phiên bản chạy trên Android.

Biểu mẫu thêm khoản chi sắp xếp số tiền ở đầu, sau đó là tên, thời điểm, danh mục, kết quả ngân sách và ghi chú. Cấu trúc này hỗ trợ kiểm tra thông tin quan trọng trước khi lưu. Màn hình chọn dữ liệu trình bày cả dữ liệu trên điện thoại và dữ liệu trực tuyến để người dùng biết phạm vi quyết định hợp nhất hoặc thay thế.

Kết quả kiểm chứng liên quan đến phần Flutter được ghi trong docs/VALIDATION.md: 29 kiểm thử Flutter và 77 phép kiểm tra độc lập đã đạt; gói debug đã được dựng và ứng dụng đã khởi động trên máy ảo Android. Kiểm thử nhiều người dùng tương tác đầy đủ trên Android vẫn cần thực hiện tiếp.

::: page
# 12 Trần Đình Hiếu 30 phần trăm
## 12 1 Phạm vi backend và hợp đồng API

Trần Đình Hiếu phụ trách thiết kế cơ sở dữ liệu, xây dựng backend và xử lý nghiệp vụ phía máy chủ. Phần backend sử dụng Java 21, Spring Boot, JPA, Spring Security và PostgreSQL. Các lớp controller tiếp nhận yêu cầu, use case kiểm tra nghiệp vụ và repository truy cập dữ liệu. Migration Flyway tạo bảng, chỉ mục, trigger và view cho môi trường mới.

| Nhóm API | Đường dẫn tiêu biểu | Nhiệm vụ |
| --- | --- | --- |
| Xác thực | POST /auth/register, /auth/login, /auth/refresh, /auth/logout | Tạo tài khoản và quản lý phiên. |
| Cá nhân | /entries, /categories, /buckets | Tra cứu và quản lý dữ liệu cá nhân. |
| Đồng bộ | POST /sync/push; GET /sync/changes; POST /sync/reconcile | Nhận, trả thay đổi và hợp nhất dữ liệu khách. |
| Nhóm | /groups; /groups/{id}/invitations | Quản lý nhóm, thành viên và mã mời. |
| Hóa đơn | /groups/{id}/expenses; .../split-preview | Xem trước phần chia, tạo và đọc hóa đơn. |
| Điều chỉnh | .../expenses/{id}/corrections; .../corrections/{id}/approve | Gửi yêu cầu và xử lý quyết định điều chỉnh. |
| Hoàn trả | /groups/{id}/repayments; /groups/{id}/balances | Ghi nhận hoàn trả và tính công nợ. |
| Báo cáo và thông báo | /reports/overview; /notifications | Tổng hợp số liệu và thông báo. |

Một số hàng dùng đường dẫn rút gọn để thể hiện nhóm tài nguyên. Từng phương thức HTTP, trường dữ liệu và điều kiện quyền phải tuân theo controller cùng DTO tương ứng trong mã nguồn.

Mật khẩu được băm bằng BCrypt. API kiểm tra danh tính và quyền truy cập trước khi thay đổi dữ liệu. Các thao tác cần chống gửi trùng nhận Idempotency-Key; cập nhật có kiểm soát phiên bản sử dụng version hoặc baseVersion theo loại yêu cầu. Lỗi trả mã nghiệp vụ để ứng dụng phân biệt lỗi nhập liệu, hết quyền và xung đột dữ liệu.

::: page
# 12 2 Tạo và điều chỉnh hóa đơn chung

@diagram group_flow 5.6

Hình 9 mô tả luồng tạo hóa đơn. Thành viên nhập tiêu đề, tổng tiền, thời điểm, danh mục nhóm, người thanh toán và danh sách tham gia. Máy chủ kiểm tra quyền ghi, tính hợp lệ của thành viên và kết quả chia. Khi hợp lệ, hóa đơn cùng các phần chia được lưu trong một transaction; dữ liệu cá nhân liên quan được đưa vào luồng đồng bộ.

### Thuật toán chia tiền

Với chia đều, tổng tiền được đổi sang số nguyên theo thang 1/100. Đặt T là tổng theo thang này, n là số người; mỗi người nhận phần cơ sở q = T div n. Phần dư r = T mod n được phân lần lượt cho r người đầu theo thứ tự yêu cầu, mỗi người thêm một đơn vị 1/100. Cột roundingAdjustment ghi nhận phần làm tròn được cộng thêm.

Ví dụ, 100,00 USD chia cho ba người cho kết quả 33,34; 33,33; 33,33 USD. Với chia số tiền cụ thể, máy chủ kiểm tra từng phần và tổng bằng đúng số tiền hóa đơn. Backend và Flutter đều cần từ chối phần chia không dương; không thể chỉ kiểm tra tổng đúng rồi chấp nhận mọi thành viên.

### Quy trình điều chỉnh

UC02 Điều chỉnh hóa đơn bắt đầu từ một hóa đơn hiện có. Người yêu cầu nhập nội dung mới hoặc yêu cầu hủy; hệ thống lưu baseVersion, dữ liệu trước sau và danh sách phản hồi liên quan. Các quyết định duyệt, từ chối hoặc rút yêu cầu làm thay đổi trạng thái theo nghiệp vụ. Khi yêu cầu được hoàn tất hợp lệ, hóa đơn và các phần chi liên quan được cập nhật cùng lịch sử hoạt động.

Khó khăn chính là xác định đúng người bị ảnh hưởng, bảo toàn dữ liệu trước khi sửa và không áp dụng yêu cầu dựa trên phiên bản cũ. Khi phát sinh xung đột, người dùng cần tải lại nội dung hiện tại trước khi lập một yêu cầu mới.

::: page
# 12 3 Công nợ hoàn trả và toàn vẹn dữ liệu
## Ca sử dụng ghi nhận hoàn trả

| Thuộc tính | Nội dung |
| --- | --- |
| Mã và tác nhân | UC03 Ghi nhận hoàn trả; thành viên đang có khoản nợ trong nhóm. |
| Điều kiện trước | Nhóm cho phép ghi; người nhận là thành viên đang hoạt động và khác người gửi. |
| Luồng chính | Xem số dư; chọn người nhận; nhập tiền và thời điểm; backend kiểm tra giới hạn; tạo khoản pending; người nhận xác nhận hoặc từ chối. |
| Ràng buộc | Số tiền dương, không vượt nợ còn có thể ghi nhận sau khi trừ các khoản pending đã gửi; thời điểm không nằm trong tương lai. |
| Kết quả | Khi confirmed, số dư được tính lại. Khi rejected hoặc cancelled, không ghi nhận tác động như một hoàn trả đã xác nhận. |
| Ngoại lệ | Lỗi mạng thử lại bằng khóa chống lặp; vượt nợ trả về giới hạn để ứng dụng hướng dẫn nhập lại. |

Số dư được hiểu theo công thức: tiền đã thanh toán thay nhóm trừ phần chi phải chịu, cộng hoàn trả đã xác nhận gửi đi, trừ hoàn trả đã xác nhận nhận về. Số dương nghĩa là được nhận lại; số âm nghĩa là còn nợ. Tổng số dư của đầy đủ các bên liên quan phải cân bằng khi dữ liệu hợp lệ.

Ví dụ, Minh thanh toán 120 USD cho ba người chia đều. Minh có số dư +80 USD, Hiếu và Hoàng mỗi người -40 USD. Khi Hiếu gửi 40 USD và Minh xác nhận, số dư của Minh còn +40 USD, Hiếu về 0 và Hoàng vẫn -40 USD. Chi tiêu cá nhân của mỗi người vẫn là 40 USD; khoản hoàn trả không làm tổng chi của nhóm tăng thêm.

Backend sử dụng transaction cho các thay đổi liên quan nhiều bảng. Khóa ngoại và ràng buộc CHECK bảo vệ dữ liệu cơ bản; trigger kiểm tra tổng phần chia; view tổng hợp công nợ. Nhật ký và yêu cầu đảo hoàn trả lưu dấu vết xử lý thay vì xóa tùy ý thông tin đã được hai bên xác nhận.

Phần khó còn lại là hoàn thiện kiểm tra đóng nhóm, xử lý tiền tệ như dữ liệu chính thức và kiểm thử cạnh tranh khi nhiều yêu cầu xảy ra đồng thời. Mã nguồn có bộ kiểm thử API cho xác thực, hóa đơn, điều chỉnh, hoàn trả và giới hạn dữ liệu; báo cáo không coi sự tồn tại của các tệp kiểm thử là bằng chứng toàn bộ bộ kiểm thử backend đã được chạy đạt trong lần lập báo cáo.

::: page
# 13 Nguyễn Công Hoàng 30 phần trăm
## 13 1 Phạm vi thiết kế giao diện

Nguyễn Công Hoàng phụ trách thiết kế giao diện và luồng tương tác. Phạm vi gồm bố cục màn hình, hệ thống thành phần, màu, chữ, điều hướng và các trạng thái của thao tác. Bộ tham chiếu lưu trong design gồm 71 khung màn hình và các bảng thành phần; số khung bao gồm nhiều biến thể trạng thái của cùng chức năng.

@diagram navigation 5.65

Hình 10 mô tả điều hướng chính. Năm tab Home, Buckets, History, Groups và Reports phục vụ tác vụ thường xuyên; thông báo và tài khoản được mở từ thanh trên. Các biểu mẫu và màn hình chi tiết nằm dưới tab hoặc chức năng tương ứng.

## 13 2 Quy tắc thiết kế

| Thành phần | Quy tắc | Mục đích |
| --- | --- | --- |
| Chữ | Font Inter; phân cấp số tiền, tiêu đề, nội dung và nhãn phụ. | Ưu tiên đọc đúng giá trị và mục đích từng vùng. |
| Màu chính | Nền trắng, chữ và nút chính xám đậm #111827. | Giữ sự nhất quán giữa các màn hình. |
| Trạng thái | Xanh cho thu hoặc được nhận; đỏ cho nợ, vượt mức và hành động xóa; vàng cho cảnh báo. | Hỗ trợ nhận biết, luôn kèm nhãn chữ để tránh chỉ phụ thuộc màu. |
| Bố cục | Lề chính khoảng 16; card bo góc; nhóm trường theo nội dung. | Giảm mật độ và giúp đối chiếu thông tin. |
| Tương tác | Nút chính rõ ràng, vùng chạm tham chiếu tối thiểu khoảng 44. | Hạn chế chạm nhầm trên điện thoại. |
| Thành phần dùng lại | Button, Input, App bar, Bottom nav, Bucket row, State panel. | Giữ cách dùng và trạng thái nhất quán. |

::: page
# 13 3 Thiết kế lịch sử và báo cáo

@screens S07a.png|S13a.png

Hình 11 và Hình 12 là giao diện tham chiếu của lịch sử và báo cáo. Lịch sử đặt tìm kiếm và bộ lọc phía trên, nhóm giao dịch theo thời điểm để người dùng đối chiếu nhanh. Báo cáo ưu tiên tổng chi, cơ cấu danh mục và nội dung so sánh thay vì đưa mọi số liệu vào cùng một biểu đồ.

Luồng tra cứu bắt đầu từ chọn tháng hoặc bộ lọc, sau đó xem danh sách và mở chi tiết. Nếu không có giao dịch phù hợp, màn hình cần giải thích trạng thái rỗng và cung cấp hành động xóa bộ lọc. Trạng thái chưa có dữ liệu lần đầu cần dẫn người dùng tới thao tác thêm giao dịch.

Thiết kế tham chiếu sử dụng USD trong ví dụ. Phiên bản ứng dụng hiện có lựa chọn tiền tệ; khi áp dụng thiết kế phải giữ loại tiền cạnh số tiền và chỉ so sánh các tập dữ liệu cùng tiền tệ. Màn hình cũng cần xử lý tên danh mục dài và trường hợp cỡ chữ hệ thống tăng.

::: page
# 13 4 Thiết kế nghiệp vụ nhóm

@screens S18.png|S24.png

Hình 13 và Hình 14 là giao diện tham chiếu của biểu mẫu hóa đơn chung và màn hình số dư. Biểu mẫu phân biệt tổng hóa đơn, người đã thanh toán và phần chi của người dùng; đây là ba giá trị có thể khác nhau. Màn hình số dư thể hiện rõ người còn nợ và người được nhận, từ đó dẫn tới thao tác ghi nhận hoàn trả.

Luồng thêm chi phí gồm nhập thông tin, chọn người thanh toán và người tham gia, chọn cách chia, xem lại kết quả rồi lưu. Chia chính xác cần hiển thị số tiền từng người và phần chênh còn lại. Nếu tổng chưa khớp hoặc một phần chia không hợp lệ, người dùng phải sửa dữ liệu trước khi lưu.

Với yêu cầu điều chỉnh, giao diện cần đặt dữ liệu cũ và mới cạnh nhau theo từng trường bị thay đổi, kèm trạng thái và hành động người hiện tại có thể thực hiện. Khi nhóm chỉ đọc hoặc thành viên không còn quyền, các nút thay đổi phải được ẩn hoặc vô hiệu hóa với lý do phù hợp.

::: page
# 13 5 Trạng thái tương tác và bàn giao

## Ca sử dụng thiết kế hành vi lưu biểu mẫu

UC04 mô tả cách giao diện hỗ trợ người dùng hoàn tất một biểu mẫu. Điều kiện đầu là biểu mẫu đã mở và các lựa chọn cần thiết được tải. Người dùng nhập dữ liệu; giao diện kiểm tra, hiển thị bản xem trước nếu có và cho phép lưu khi đủ điều kiện. Trong lúc xử lý, nút lưu thể hiện trạng thái chờ để tránh thao tác lặp ngoài ý muốn.

| Trạng thái | Cách thể hiện | Hành động tiếp theo |
| --- | --- | --- |
| Đang tải | Chỉ báo tiến trình tại vùng đang lấy dữ liệu. | Chờ kết quả; không khẳng định dữ liệu rỗng. |
| Chưa có dữ liệu | Thông điệp cụ thể theo chức năng. | Thêm giao dịch, tạo nhóm hoặc điều chỉnh bộ lọc. |
| Nhập không hợp lệ | Thông báo cạnh trường liên quan; giữ nội dung đã nhập. | Sửa trường lỗi. |
| Mạng lỗi | Thông báo thao tác chưa hoàn tất và cho thử lại. | Thử lại với cùng thao tác hoặc quay lại. |
| Đã lưu trên thiết bị | Nhãn Saved on this phone hoặc trạng thái tương ứng. | Tiếp tục dùng; tài khoản đồng bộ khi có kết nối. |
| Cần xử lý đồng bộ | Chỉ dẫn tới danh sách lỗi trong tài khoản. | Thử lại hoặc xử lý thay đổi bị từ chối. |
| Xung đột hoặc hết quyền | Nêu việc dữ liệu hoặc quyền đã thay đổi. | Tải lại nội dung và lựa chọn hành động hợp lệ. |

## Kết quả và hướng hoàn thiện

Bộ thiết kế và tài liệu DESIGN.md cung cấp quy tắc để triển khai các màn hình, gồm biểu mẫu, card ngân sách, trạng thái đồng bộ, nhóm và các hộp thoại xác nhận. Phần Flutter sử dụng các thành phần dùng chung tương ứng để hạn chế chênh lệch giữa các màn hình.

Khó khăn chính là trình bày nghiệp vụ có nhiều trạng thái mà vẫn giúp người dùng hiểu đúng số tiền và quyền thao tác. Hướng hoàn thiện gồm kiểm thử khả dụng với người dùng, đối chiếu trên điện thoại màn hình nhỏ, kiểm tra cỡ chữ lớn, độ tương phản và khả năng truy cập. Bộ thiết kế không thay thế kiểm thử trực quan trên phiên bản Android đang chạy.

::: page
# 14 Kết quả kiểm chứng và kịch bản nghiệm thu

Kết quả dưới đây tổng hợp theo bản ghi mới nhất ngày 17 tháng 12 năm 2026 trong docs/VALIDATION.md và README.md. Các bản ghi cũ về lỗi môi trường đã được ghi đè về trạng thái bởi lần kiểm chứng mới hơn; chúng không được dùng để kết luận ứng dụng hiện không dựng hoặc không chạy được.

| Nội dung | Kết quả đã ghi nhận | Giới hạn của kết luận |
| --- | --- | --- |
| Định dạng và phân tích tĩnh | Đạt kiểm tra định dạng và phân tích mã Dart. | Không thay thế kiểm tra nghiệp vụ khi chạy. |
| Kiểm thử Flutter | 29 kiểm thử đạt. | Chưa chứng minh mọi hành vi plugin Android. |
| Kiểm tra logic độc lập | 77 phép kiểm tra đạt. | Tập trung logic tiền, ngân sách, đồng bộ và phục hồi. |
| API trực tiếp | 10 kiểm tra trong verify_currency_sync.dart đạt theo biên bản. | Tiền tệ cá nhân vẫn có giới hạn giữa các thiết bị. |
| Backend demo | API và PostgreSQL khởi động; dữ liệu demo được tạo lại qua API. | Chưa phải kiểm thử tải hoặc môi trường sản xuất. |
| Android | Dựng, cài gói debug và khởi động trên emulator-5554. | Chưa nghiệm thu đầy đủ nhiều người dùng và chưa hoàn tất gói phát hành. |

## Kịch bản nghiệm thu tiếp theo

| Mã | Các bước chính | Kết quả cần quan sát |
| --- | --- | --- |
| NT01 | Tắt mạng; thêm chi khách; đóng và mở lại ứng dụng. | Giao dịch còn đúng số tiền, danh mục và tiền tệ. |
| NT02 | Đăng nhập khi có dữ liệu khách; lần lượt kiểm tra hợp nhất và dùng trực tuyến. | Không mất dữ liệu khi lỗi; kết quả đúng lựa chọn. |
| NT03 | Ba tài khoản tạo hóa đơn 120 USD chia đều. | Mỗi người chịu 40 USD; người thanh toán được nhận lại 80 USD. |
| NT04 | Một người ghi hoàn trả, người nhận xác nhận. | Số dư thay đổi; tổng chi tiêu không tăng. |
| NT05 | Sửa hóa đơn khi một thiết bị đang giữ phiên bản cũ. | Không áp dụng âm thầm nội dung dựa trên phiên bản không hợp lệ. |
| NT06 | Tạo lịch ngày 31; kiểm tra tháng ngắn, mở lại sau nhiều kỳ và gửi lại sau lỗi. | Ngày đến hạn đúng quy tắc; không tạo trùng cùng kỳ. |
| NT07 | Đăng xuất còn thao tác chờ, rồi chuyển tài khoản. | Có cảnh báo phù hợp; không lộ dữ liệu của phiên trước. |

::: page
# 15 Triển khai kết luận và tài liệu tham khảo
## 15 1 Triển khai môi trường demo

Backend sử dụng PostgreSQL 16 và API Java chạy trong Docker Compose. Từ thư mục dự án, tool/run_demo.sh dựng và khởi động môi trường demo, kiểm tra sức khỏe dịch vụ rồi tạo dữ liệu thông qua API. Cổng máy chủ mặc định của demo là 8081. Địa chỉ truy cập từ Android Emulator là http://10.0.2.2:8081; thiết bị thật cần đường mạng hoặc cấu hình chuyển tiếp phù hợp.

Phía Flutter chạy sau khi cài phụ thuộc bằng flutter pub get. Tham số API_BASE_URL được truyền qua dart-define khi chạy hoặc dựng ứng dụng. Cấu hình URL có hiệu lực lúc biên dịch nên cần khởi động lại hoặc dựng lại khi thay đổi. Bản phát hành cần HTTPS và cấu hình chữ ký riêng; gói release hiện chưa được xem là sẵn sàng phân phối.

## 15 2 Kết luận

Nhóm đã xây dựng ứng dụng Finance Tracker với sổ thu chi cá nhân ngoại tuyến, ngân sách tháng, báo cáo, đồng bộ tài khoản và các nghiệp vụ chi tiêu nhóm. Thiết kế tách hóa đơn với phần chia giúp phản ánh đúng chi phí của mỗi người; cơ chế hoàn trả có xác nhận giúp theo dõi công nợ mà không làm tăng tổng chi tiêu.

Kết quả hiện có đủ cơ sở cho demo và tiếp tục nghiệm thu. Các phần cần ưu tiên hoàn thiện là lưu tiền tệ chính thức trên máy chủ, kiểm tra đầy đủ điều kiện đóng nhóm, lịch định kỳ khi ứng dụng không chạy và kiểm thử tương tác Android nhiều người dùng.

## Tài liệu tham khảo

[1] Money Lover. Trang giới thiệu chức năng ghi chép, ngân sách và báo cáo. https://moneylover.me/ — truy cập ngày 17 tháng 12 năm 2026.

[2] Splitwise. Trang giới thiệu theo dõi chi phí chung và số dư. https://www.splitwise.com/ — truy cập ngày 17 tháng 12 năm 2026.

[3] Tài liệu Yêu cầu bài tập nhóm Mobile App 11.2025. Khung trang bìa, công việc chung và kết quả từng thành viên.

[4] Dự án Finance Tracker. README.md; PLAN.md; docs/VALIDATION.md; docs/DEMO.md; design/DESIGN.md và design/screens. PLAN.md được dùng làm định hướng, mã nguồn hiện tại được ưu tiên khi có khác biệt về cách triển khai.

[5] Mã nguồn Flutter. pubspec.yaml; lib/core/db/app_database.dart; lib/core/money/money.dart; lib/features và test; tool/self_test.dart, tool/verify_currency_sync.dart.

[6] Mã nguồn backend hieutrandinh/lap-trinh-mobile, revision 34418e8 trong thư mục backend. Migration V1__init.sql; các controller, DTO, use case và bộ kiểm thử API.
