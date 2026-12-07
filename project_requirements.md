# Yêu cầu nghiệp vụ — Social Network for Student-generated Question Bank

## 1. Mục tiêu hệ thống

Xây dựng ứng dụng Flutter có trải nghiệm mạng xã hội gần giống Facebook dành cho sinh viên, kết hợp chức năng đề xuất và quản lý ngân hàng câu hỏi.

- Sinh viên đăng bài, kết bạn, tương tác, chat 1-1 và nhận thông báo.
- Sinh viên đề xuất câu hỏi cho các môn học và khai báo trung thực câu hỏi do tự làm hay AI tạo.
- Giảng viên duyệt, chỉnh sửa và quyết định giữ hoặc loại câu hỏi.
- Từ các câu được đề xuất, chọn 40 câu để thi thử giữa kỳ.
- Các câu còn lại được đưa vào ngân hàng đề cuối kỳ và loại khỏi ngân hàng cũ số lượng câu tương ứng.
- Hệ thống hỗ trợ tạo đề thi ngẫu nhiên hoặc có chủ đích từ ngân hàng câu hỏi, ưu tiên câu hỏi single-choice.

Swagger hiện hành:

- UI: `https://hieudv.id.vn/api/v1/swagger-ui/index.html`
- OpenAPI JSON: `https://hieudv.id.vn/api/v1/docs/openapi.json`

Swagger là nguồn xác định contract request/response hiện hành. File này là nguồn xác định phạm vi và hành vi nghiệp vụ của ứng dụng Flutter.

Thứ tự ưu tiên khi triển khai:

1. Yêu cầu nghiệp vụ của giảng viên trong file này quyết định chức năng nào được xuất hiện trên client.
2. OpenAPI hiện hành quyết định endpoint, request, response, enum và quyền truy cập.
3. Nếu hai nguồn chưa khớp, phải dừng phần bị ảnh hưởng và xác nhận lại; không tự tạo endpoint, tự đổi schema hoặc mở thêm tính năng.

## 2. Tài khoản và xác thực

- Giai đoạn hiện tại chỉ làm đăng nhập và quản lý phiên; không triển khai đăng ký, OTP hoặc xác minh email trên client.
- Tên đăng nhập là email do trường cấp.
- Không hard-code tài khoản hoặc mật khẩu test trong source code.
- Tài khoản test do giảng viên cấp có mật khẩu chứa ký tự đặc biệt, vì vậy validation màn đăng nhập không được từ chối ký tự đặc biệt. Rule tạo mật khẩu mới phải tuân theo backend hiện hành.
- Màn hình đăng nhập không hiển thị danh sách nhiều tài khoản đã từng đăng nhập.
- Không cho phép người dùng tự xóa tài khoản.
- Flutter native tích hợp `/auth/native/login`, `/auth/native/logout`, `/auth/native/refresh`; Flutter Web/PWA dùng `/auth/login`, `/auth/logout`, `/auth/refresh`. API nghiệp vụ vẫn dùng chung Bearer access token. Client cũng tích hợp `/auth/change-password`, `GET/PUT /users/me` và `GET /users/{userId}`.
- Ảnh đại diện và ảnh bìa không được nhập URL thủ công. Client chọn/chụp ảnh, upload multipart qua `POST /medias/upload` với `purpose=AVATAR` hoặc `purpose=COVER`, lấy `data.url`, sau đó mới gửi URL đó trong `PUT /users/me`.
- Swagger cũng hỗ trợ luồng `POST /medias/presign` để upload trực tiếp lên R2 và `POST /medias/verify` để xác minh URL. Màn sửa hồ sơ hiện dùng luồng upload qua backend để giảm độ phức tạp và vẫn đúng contract.
- Không expose `DELETE /users/me` trên client vì yêu cầu nghiệp vụ không cho người dùng tự xóa tài khoản, dù OpenAPI backend có endpoint lên lịch xóa sau 30 ngày.
- Không tích hợp `/auth/register`, `/auth/verify` hoặc `/auth/resend-verify`.
- Access token được gửi bằng `Authorization: Bearer <AT>` và có hạn 15 phút.
- Refresh token phải được lưu bằng secure storage trên thiết bị; tuyệt đối không log hoặc đưa token vào URL.
- Khi refresh, chỉ cho phép một refresh chạy tại một thời điểm, thay cả access token và refresh token, rồi retry request nghiệp vụ tối đa một lần.
- Khi khôi phục phiên sau khi mở lại ứng dụng, client phải tải `GET /users/me` để khôi phục đầy đủ user ID và role; không được chỉ dựa vào việc token còn tồn tại rồi để session/role rỗng.
- API JSON dùng envelope `code`, `message`, `data`. Xét cả HTTP status và `code`; không so sánh chuỗi `message` để xác định thành công.

Mọi endpoint trên được ghép với base URL có prefix `/api/v1`.

## 2.1. Contract xác thực Web/native hiện hành

- API có base path `/api/v1`.
- Flutter native Android/iOS/desktop đăng nhập bằng `/auth/native/login`, refresh bằng body tại `/auth/native/refresh` và đăng xuất bằng `/auth/native/logout`.
- Login gửi tối thiểu `email`, `password`, `device_id`, `platform`; có thể gửi thêm `device_name`, `fid`, `os_version`, `app_version` theo schema hiện hành.
- `device_id` phải là UUID ổn định của installation, không tạo lại ở mỗi request.
- Flutter Web/PWA dùng `/auth/login` với `platform=WEB`, `/auth/refresh` không có body và `/auth/logout` với Bearer access token.
- Web giữ access token trong memory. Refresh token WEB nằm trong cookie Strict/HttpOnly; không lưu token vào localStorage, sessionStorage hoặc IndexedDB.
- Web refresh phải gửi cookie/credentials. Không dùng `platform=WEB` rồi kỳ vọng cookie tự hoạt động cross-site.
- Refresh token có kênh do server ký. Không đổi RT WEB sang native/body và không đổi RT NATIVE sang cookie/web.
- Tài khoản `ACTIVE` mới nhận cặp access/refresh token đầy đủ.
- Nếu `account_state` chưa `ACTIVE`, server chỉ cấp access token loại `ONBOARDING`, không cấp refresh token. Client thực hiện xác minh email hoặc đổi mật khẩu theo trạng thái rồi yêu cầu đăng nhập lại.
- Swagger Authorize dùng `access_token`, không dùng `refresh_token` và không cần nhập thêm tiền tố `Bearer` trong ô Value.

### Ngoại lệ tương thích theo phạm vi giảng viên giao

- Khi banner Swagger báo `AUTH_LEGACY_JSON_ENABLED=true`, `/auth/login` có thể tạm nhận platform non-WEB và `/auth/refresh` có thể tạm nhận refresh token trong body nếu không có cookie.
- Luồng tương thích có thể trả HTTP 200 và `code=1000` nhưng `message` là cảnh báo; đây là lý do client không được so sánh message với chuỗi `Thành công`.
- Không trộn cookie và body của các tài khoản khác nhau, không đổi token đã ký WEB/NATIVE sang kênh `LEGACY_JSON`.
- Backend dự kiến loại bỏ toàn bộ `LEGACY_JSON` sau bảo vệ. Flutter native không phụ thuộc nhánh tương thích này; `/auth/login` và `/auth/refresh` cũ chỉ còn dành cho Web/cookie theo contract hiện hành.

### CORS và môi trường chạy

- Browser client local hiện được allowlist cho HTTP `localhost` và `127.0.0.1` tại các cổng `3000`, `3001`, `5173`, `5174`.
- Domain, cổng local hoặc HTTPS local khác phải được backend đăng ký origin riêng; không giả định mọi origin đều được phép.
- HTTP client native thông thường không chịu CORS của browser. Flutter Web và JavaScript trong WebView vẫn chịu quy tắc browser.
- Upload trực tiếp lên Cloudflare R2 qua presigned URL còn phụ thuộc CORS của bucket.

### Quy ước dữ liệu và lỗi

- JSON request/response sử dụng `snake_case` theo OpenAPI.
- `data` có thể là object, danh sách, cursor page hoặc `null` tùy endpoint.
- Lỗi validation có thể trả danh sách cặp field/message trong `data`.
- Luôn đọc đồng thời HTTP status và `code`; `message` chỉ dùng để hiển thị phù hợp, không dùng làm điều kiện nghiệp vụ.

## 3. Bài viết, ảnh và trải nghiệm xem nội dung

- Bài viết chỉ có một chế độ hiển thị là `PUBLIC`.
- Nội dung bài viết tối đa 500 từ.
- Có thể sửa và xóa bài viết.
- Sau khi tạo, sửa hoặc xóa bài thành công, điều hướng theo kịch bản giống Facebook về màn hình phù hợp và cập nhật dữ liệu ngay.
- Bài viết dài có nút **Xem thêm**. Sau khi mở rộng thì không có thao tác thu gọn lại.
- Không cho phép tag người dùng khác trong bài viết, bình luận hoặc tin nhắn.
- Yêu cầu tổng quát không giới hạn số ảnh, nhưng phạm vi bài tập và client hiện tại bắt buộc giới hạn tối đa 4 ảnh cho một bài viết.
- Mỗi ảnh upload tối đa 4 MB, không hỗ trợ ảnh động.
- Cho phép chụp ảnh ngay trong ứng dụng và chọn ảnh có sẵn trên thiết bị.
- Ảnh phải hiển thị theo crop/alignment ở trung tâm.
- Trải nghiệm xem ảnh cá nhân, ảnh bài viết và video phải gần giống Facebook.
- Giảng viên/ADMIN tải video bài giảng MP4 hoặc WebM trực tiếp lên R2 theo
  multipart qua nhóm endpoint `/lecturer/medias/lecture-uploads`. Client sinh
  UUID ổn định cho phiên, tải từng part bằng presigned URL mà không gửi Bearer
  token tới R2, complete rồi dùng `MediaItem` trả về để tạo bài
  `LEARNING_VIDEO` gắn với môn học. Video tối đa theo cấu hình backend, mặc định
  2 GiB; client hỗ trợ tiếp tục các part đã tải trong cùng phiên.
- Mỗi bài viết đều có chức năng báo cáo vi phạm.

## 4. Feed và tìm kiếm

- Feed không hiển thị nội dung của những tài khoản nằm trong quan hệ block ở bất kỳ chiều nào theo contract backend.
- Ưu tiên hiển thị bài viết của bạn bè trước, sắp xếp theo thời gian.
- Khi đã hết bài của bạn bè, hiển thị ngẫu nhiên bài public của người dùng khác, vẫn ưu tiên yếu tố thời gian.
- Trang chủ có tìm kiếm full-text.
- Tìm kiếm không phụ thuộc cứng vào thứ tự từ. Ví dụ truy vấn `đội bóng Nam Việt đá` vẫn phải tìm được bài chứa `đội bóng Việt Nam đá`.

## 5. Like và bình luận

- Client chỉ có một loại cảm xúc là `LIKE`; không hiển thị `LOVE`, `WOW` hoặc reaction khác dù backend có hỗ trợ.
- Bất kỳ người dùng nào không bị chặn đều có thể xem, like và bình luận bài public.
- Chỉ hiển thị tổng số lượt thích; không cho xem danh sách người đã thích bài.
- Không cho phép bày tỏ cảm xúc đối với bình luận.
- Bình luận tối đa 500 từ.
- Bình luận chỉ chứa văn bản, HTTP link và/hoặc emote.
- Chủ bài viết không được xóa bình luận của người khác.
- Chủ bình luận không được sửa bình luận.
- Cho phép nhập emotion trong bài viết, bình luận và tin nhắn bằng các chuỗi ký tự đặc biệt.

## 6. Bạn bè, block và quyền riêng tư

- Người dùng có thể block hoặc unblock bất kỳ tài khoản nào.
- Sau khi unblock, không có thời gian chờ trước khi block lại.
- Khi A block B, quan hệ bạn bè giữa A và B bị hủy.
- A và B không thể xem trang cá nhân của nhau.
- A và B không thể gửi tin nhắn cho nhau hoặc mở kết nối chat mới.
- Like và bình luận cũ không bị xóa vật lý khi block.
- Nội dung tương tác cũ của người bị block chỉ bị ẩn với người đã block theo quy tắc hiển thị; dữ liệu vẫn tồn tại đối với những người có quyền xem.
- Mọi danh sách, feed, trang cá nhân và kết nối realtime phải áp dụng bộ lọc block, không chỉ ẩn ở UI sau khi đã tải dữ liệu.

## 7. Chat

- Chỉ hỗ trợ chat trực tiếp 1-1.
- Không cho phép tạo nhóm, tham gia nhóm hoặc chat nhóm dù backend có endpoint hỗ trợ.
- Không cho phép tag người dùng trong đoạn chat.
- Màn danh sách tin nhắn phải có ô tìm kiếm người dùng theo họ tên, email hoặc mã sinh viên/cán bộ qua `GET /search?type=USER`. Khi chọn một kết quả, client tạo hoặc lấy cuộc trò chuyện 1-1 qua `POST /conversations/direct` và mở thẳng màn chat bằng GoRouter.
- Chat 1-1 hỗ trợ gửi ảnh tĩnh từ camera hoặc thư viện. Client kiểm tra ảnh tối đa 4 MB, không nhận ảnh động, upload qua `POST /medias/upload?purpose=CHAT`, sau đó gửi `message_type=IMAGE` và URL nhận được qua `/app/chat.send`.
- Block phải ngăn cả REST và WebSocket/realtime chat giữa hai tài khoản.

## 7.1. Contract realtime hiện hành

- Kết nối SockJS tại base URL `/api/v1/ws`; khi CONNECT gửi header `Authorization: Bearer <access_token>`.
- Client gửi frame STOMP qua application prefix `/app` và nhận sự kiện riêng tư qua `/user`.
- Các destination chính gồm `/app/chat.send`, `/app/chat.read` và `/app/chat.typing`.
- Client subscribe `/user/queue/messages` để nhận tin nhắn, trạng thái đã đọc, typing và sự kiện thu hồi.
- ID hội thoại và tin nhắn phải lấy từ REST API; không tự sinh ID nghiệp vụ ở client.
- Khi token hết hạn hoặc quan hệ block thay đổi, client phải đóng/khởi tạo lại kết nối theo trạng thái xác thực và quyền hiện hành.
- Backend có mô tả sự kiện chat nhóm, nhưng Flutter client trong phạm vi bài tập phải bỏ qua toàn bộ UI và luồng tạo/tham gia/quản trị nhóm.

## 8. Push notification và thiết bị

Các sự kiện cần hỗ trợ thông báo đẩy:

- Có người thích bài viết của người dùng.
- Có người bình luận bài viết của người dùng.
- Bạn bè đăng bài viết mới.
- Có người gửi tin nhắn.
- Có người gửi lời mời kết bạn.
- Tài khoản đăng nhập trên thiết bị khác.

Client đồng bộ Firebase Installation ID theo contract quản lý thiết bị hiện hành và phải hủy đăng ký FID khi logout/xóa liên kết thiết bị theo đúng endpoint backend.

- Tài liệu ảnh cũ mô tả `POST/DELETE /devices/register`, nhưng OpenAPI hiện hành không còn hai endpoint này.
- Contract hiện hành dùng `POST /devices/fid` để đồng bộ FID và `POST /devices/fid/unregister` để hủy đăng ký. Không tự ghép endpoint cũ vào client nếu backend chưa khôi phục contract đó.

Thiết lập thông báo gồm:

- Tắt hoàn toàn push notification.
- Bật thông báo với âm thanh mặc định.
- Bật thông báo với file âm thanh có giọng nói do sinh viên tự thu âm.

Ứng dụng IT4788 có nút đóng để tắt hoàn toàn ứng dụng.

## 9. Đề xuất và duyệt câu hỏi

- Sinh viên upload câu hỏi và khai báo nguồn gốc `Tự làm` hoặc `AI tạo` một cách trung thực.
- Thông tin nguồn gốc này phải ẩn với giảng viên trong toàn bộ UI và DTO dành cho giảng viên.
- Quy trình duyệt:
  1. Giảng viên chọn các câu tiềm năng.
  2. Chuyển câu sang trạng thái **Cần edit**; điểm cộng của sinh viên được chốt/bảo lưu ở bước này.
  3. Giảng viên chỉnh sửa nếu cần và quyết định giữ hoặc loại.
- Giảng viên có thể chat với AI/LLM ngay trong hệ thống để yêu cầu chỉnh sửa hoặc cải thiện văn phong câu hỏi.
- Có thể tạo đề thi từ ngân hàng bằng cách chọn ngẫu nhiên hoặc có chủ đích, ưu tiên định dạng single-choice.
- Client tích hợp `POST /sessions/propose`, `GET /sessions/my-submissions` và `GET /sessions/my-submissions/{sessionId}` theo OpenAPI hiện hành.
- Client tích hợp `PUT/DELETE /sessions/my-submissions/{sessionId}`. Chỉ chủ sở hữu được sửa hoặc xóa phiên `PENDING`; không hiển thị thao tác này khi phiên đã được xử lý.
- Sau khi tạo đề xuất, thay màn tạo bằng màn chi tiết nhưng phải giữ màn danh sách trong back stack. Sau khi sửa hoặc xóa, quay về màn trước và tải lại dữ liệu thay vì xóa toàn bộ lịch sử điều hướng.
- Client tích hợp `POST /questions/{questionId}/answer` với mảng `selected_options` và `GET /questions/{questionId}/statistics` theo OpenAPI hiện hành.
- Client tích hợp `POST /questions/{questionId}/rate`; `rating` là số nguyên từ 0 đến 4 và `comment` không vượt quá 500 ký tự.
- Luồng duyệt của giảng viên dùng contract hiện hành: `GET /lecturer/sessions/reviewable`, `GET /lecturer/sessions/{sessionId}`, `PUT /lecturer/questions/{questionId}`, `POST /lecturer/questions/{questionId}/retry-duplicate-check`, `GET /lecturer/sessions/{sessionId}/questions/{questionId}/duplicate-matches`, `POST /lecturer/sessions/approve`, `POST /lecturer/sessions/reject` và `POST /lecturer/sessions/{sessionId}/complete-review`. Ghi quyết định duyệt/từ chối từng câu chưa chốt phiên; chỉ `complete-review` mới khóa kết quả và chuyển phiên sang `RESOLVED`. Các đường dẫn cũ `/sessions/pending`, `/sessions/{sessionId}`, `/sessions/approve`, `/sessions/reject` không tồn tại trong OpenAPI hiện hành và không được gọi từ client.
- Danh sách/chi tiết duyệt và thao tác duyệt/từ chối chỉ hiển thị cho vai trò `LECTURER` hoặc `ADMIN`. Model/UI dành cho giảng viên không chứa trường nguồn AI/tự làm của câu hỏi.
- Tài liệu ảnh cũ mô tả `GET /users/{userId}/questions`, nhưng OpenAPI hiện hành không có endpoint này. Endpoint deprecated gần nhất là `GET /users/{userId}/sessions`, chỉ cho phép xem chính tài khoản đang đăng nhập và khuyến nghị dùng `GET /sessions/my-submissions` hoặc `GET /sessions/practice-catalog`. Không tự ánh xạ endpoint cũ sang endpoint khác khi backend chưa xác nhận contract thay thế.
- Payload đề xuất dùng `course_class_id` và tối thiểu 3 câu hỏi; không dùng `subject_id` từ tài liệu ảnh cũ.
- Màn tạo đề xuất phải tải lớp học phần bằng `GET /sessions/my-enrolled-course-classes`, chỉ cho chọn các lớp có `can_propose=true` trong dropdown và không cho nhập `course_class_id` thủ công.
- Chỉ tài khoản sinh viên được tạo phiên đề xuất mới. Tài khoản giảng viên không hiển thị thao tác tạo mới.

## 9.1. Lớp học phần, môn học và chủ đề

- Giảng viên và quản trị viên được quản lý lớp học phần theo nhóm endpoint `/lecturer/course-classes` của OpenAPI hiện hành.
- Giảng viên chỉ thêm sinh viên vào lớp mình phụ trách. Client gửi danh sách MSSV qua `student_codes`, không yêu cầu nhập user ID thủ công.
- Màn quản lý lớp phải tải lớp do giảng viên phụ trách bằng `GET /lecturer/course-classes/my-classes`, hiển thị chi tiết và danh sách sinh viên trước khi cho phép thêm sinh viên.
- Tạo lớp học phần dùng danh mục môn học từ `GET /subjects`. Học kỳ được backend tự chọn theo học kỳ đang hoạt động khi client không truyền `semester_id`.
- Danh mục môn học và chủ đề công khai dùng `GET /subjects` và `GET /subjects/{subjectId}/topics`, áp dụng cho sinh viên, giảng viên và quản trị viên.
- Giảng viên chỉ mở chức năng tạo/cập nhật chủ đề từ lớp học phần mình phụ trách. Cập nhật chủ đề phải gửi lại trường `version` để backend kiểm soát xung đột.
- Các thao tác lớp học phần và quản lý chủ đề chỉ xuất hiện với vai trò `LECTURER` hoặc `ADMIN`; backend vẫn là nguồn quyết định quyền cuối cùng.

## 10. Minigame và gamification

1. **Đoán số lượng:** Sinh viên dự đoán số người tham gia đề xuất trong một khung thời gian. Kết quả nằm trong sai số ±5% được nhận điểm thưởng.
2. **Đoán tỷ lệ duyệt:** Sinh viên dự đoán số câu của chính mình, theo nhóm `AI tạo` hoặc `Tự làm`, được giảng viên chọn để nhận điểm cộng.
3. **Đoán mức độ yêu thích:** Trong đúng 10 câu hỏi của phiên đề xuất, sinh viên dự đoán mức độ yêu thích của bạn học với từng câu. Đúng từ 50% trở lên được cộng 0,25 điểm.
4. **Đoán số câu trong ngân hàng:** Chỉ ba người dự đoán chính xác nhất và sớm nhất được cộng điểm. Mỗi người chỉ được đoán một lần.
5. **Báo câu lỗi:** Sinh viên phát hiện câu lỗi, rate 0 sao và báo cáo. Nếu câu đó đã được chọn vào ngân hàng, chủ câu bị trừ điểm và người báo được cộng điểm; người báo chỉ nhận thông báo cộng điểm vào gần cuối kỳ.
6. **Dự đoán câu của LLM:** Sinh viên xem tối thiểu 7 câu và đoán câu nào do LLM tạo. Người trả lời đúng toàn bộ và sớm nhất được cộng điểm. Mỗi sinh viên chỉ trả lời một lần cho mỗi phiên chơi.

## 11. Trang quản trị

- Xây dựng trang quản trị để quản trị viên dễ dàng thêm, sửa và xóa trực tiếp các dữ liệu cần thiết.
- Các API và màn hình admin phải tách khỏi client nghiệp vụ sinh viên và tuân thủ phân quyền backend.

## 12. Phân loại MoSCoW

### Must-have — sống còn

- Auth.
- Đề xuất và duyệt câu hỏi.
- Tạo đề thi.
- Post, comment, like.
- Block/unblock.
- Friend.
- Chat 1-1.

### Should-have — ăn điểm

- Push notification và tùy chọn âm thanh.
- Tìm kiếm full-text.

### Could-have — điểm A+

- AI chat hỗ trợ sửa đề.
- BTPROP hallucination check.
- Minigame và gamification.
- Phát hiện ảnh trùng bằng pHash.

## 13. Các giới hạn client bắt buộc dù backend hỗ trợ rộng hơn

- Chỉ `PUBLIC`, không expose visibility khác.
- Chỉ `LIKE`, không expose reaction khác.
- Chỉ chat 1-1, không expose group chat.
- Không expose API tự xóa tài khoản.
- Không expose reaction trên bình luận.
- Không expose tag thành viên.
- Mỗi bài viết tối đa 4 ảnh trong phạm vi bài tập.
- Không cho giảng viên thấy nguồn gốc AI/tự làm của câu hỏi.

## 14. Checklist trước khi triển khai một chức năng

1. Đối chiếu chức năng với mức ưu tiên MoSCoW.
2. Đọc lại endpoint và schema tương ứng từ OpenAPI hiện hành.
3. Xác định đúng transport Web/native; Flutter native dùng `/auth/native/*`, Flutter Web/PWA dùng `/auth/*` với cookie theo OpenAPI hiện hành.
4. Kiểm tra các giới hạn client tại mục 13, không tự động expose toàn bộ khả năng backend.
5. Kiểm tra các quy tắc block, quyền riêng tư và phân quyền ở cả UI, repository và realtime.
6. Nếu yêu cầu trong file này chưa khớp Swagger, ghi nhận và hỏi lại thay vì tự tạo contract.
7. Đối chiếu các yêu cầu phi chức năng tại mục 15, đặc biệt là validation, cache, loading/error, offline và hiệu năng.
8. Tuân thủ cấu trúc module, GoRouter, Cubit và các quy tắc trong `guide_ai.md`.

## 15. Yêu cầu phi chức năng

### 15.1. Validation và tính nhất quán

- Tất cả dữ liệu người dùng nhập phải được kiểm tra ở client trước khi gửi lên server. Validation phía client phục vụ phản hồi nhanh nhưng không thay thế validation và phân quyền phía backend.
- Email và mật khẩu phải được kiểm tra offline bằng biểu thức chính quy phù hợp với rule nghiệp vụ trước khi gọi API.
- Khi thiết bị mất mạng, ứng dụng vẫn phải validate toàn bộ input trước. Chỉ sau khi input hợp lệ mới kiểm tra kết nối và quyết định có gửi request hay không.
- Quy tắc và nội dung thông báo validation phải được quản lý tập trung, dùng thống nhất giữa các màn hình có cùng trường dữ liệu.
- Ví dụ của giảng viên: nếu nhiều màn hình cùng nhập số điện thoại thì lỗi thừa/thiếu số đều hiển thị `Số điện thoại không đúng định dạng`. Ví dụ này không tự bổ sung đăng nhập bằng số điện thoại; tài khoản của ứng dụng vẫn dùng email trường theo mục 2.

### 15.2. Cache và tải dữ liệu trang chủ

- Trừ lần đăng nhập đầu tiên, trang chủ phải có cache để nội dung xuất hiện gần như ngay lập tức khi người dùng mở ứng dụng.
- Cache dữ liệu nội dung chỉ áp dụng cho màn hình trang chủ; không tự mở rộng cache sang màn hình chứa dữ liệu riêng tư hoặc module khác.
- Client hiển thị cache trang chủ trước, sau đó đồng bộ dữ liệu mới từ server và cập nhật lại state/cache.
- Backend dùng Redis Cache cho dữ liệu trang chủ/feed theo thiết kế backend hiện hành.
- Thao tác pull down phải refresh dữ liệu mới và cập nhật cache.
- Thao tác pull up phải tải trang tiếp theo theo cursor/pagination của API và không tạo bản ghi trùng.
- Các thao tác tạo, sửa, xóa bài hoặc thay đổi tương tác phải cập nhật hoặc vô hiệu hóa phần cache trang chủ liên quan để tránh hiển thị dữ liệu cũ sai lệch.

### 15.3. Loading, empty state và xử lý lỗi

- Khi gửi request lên server, giao diện phải hiển thị trạng thái loading phù hợp và ngăn người dùng gửi lặp thao tác ngoài ý muốn.
- Khi timeout, mất kết nối, response rỗng ở endpoint bắt buộc có payload hoặc dữ liệu sai định dạng, hiển thị thông báo lỗi kết nối thống nhất và cho phép thử lại khi phù hợp.
- Danh sách rỗng hợp lệ theo contract phải dùng empty state đúng ngữ cảnh, không được coi nhầm là lỗi kết nối.
- Mất Internet phải được phát hiện và thông báo càng sớm càng tốt để tránh request tốn tài nguyên và thời gian.
- Không chỉ dựa vào trạng thái Wi-Fi/mobile; repository phải xử lý cả timeout, socket error và lỗi server thực tế.
- Mọi exception parse dữ liệu, lỗi bất đồng bộ và lỗi widget phải được xử lý để hạn chế crash đột ngột.
- Các trạng thái Cubit phải biểu diễn rõ `initial`, `loading`, `success`, `empty` và `failure` khi chức năng có các trạng thái tương ứng.

### 15.4. Hiệu năng và trải nghiệm

- Ứng dụng phải hoạt động trơn tru, hạn chế giật khung hình, block UI thread và crash.
- Animation và chuyển trạng thái tương tác cần mô phỏng trải nghiệm Facebook nhưng vẫn phải ưu tiên độ mượt trên thiết bị thật.
- Bắt buộc hỗ trợ pull down to refresh và pull up to load more tại các danh sách phù hợp.
- Ảnh lớn phải được resize/compress/cache hiển thị phù hợp; không decode ảnh kích thước đầy đủ nếu widget chỉ cần thumbnail.
- File cài đặt phải được tối ưu: không thêm dependency, asset hoặc native binary không cần thiết; theo dõi kích thước bản release thay vì chỉ bản debug.
- Backend Java Spring Boot phải xử lý ổn định các luồng chấm điểm realtime và lưu trữ lượng lớn ảnh/tài liệu của sinh viên.

### 15.5. Privacy và bảo mật dữ liệu

- Dữ liệu liên quan đến privacy phải được mã hóa khi truyền và khi lưu trữ theo khả năng của từng tầng.
- Mọi request production dùng HTTPS/TLS. Token và bí mật trên thiết bị chỉ lưu trong secure storage, không lưu trong cache trang chủ, log, URL hoặc source code.
- Không tự phát minh thuật toán mã hóa. Nếu nghiệp vụ yêu cầu mã hóa field-level, phải dùng contract và cơ chế do backend thống nhất.
- Cache local không được làm rò rỉ nội dung của tài khoản cũ sau khi logout, đổi tài khoản, thu hồi thiết bị hoặc phiên hết hiệu lực.

### 15.6. Realtime và thông báo khẩn

- Chat và typing indicator sử dụng WebSocket/STOMP theo contract tại mục 7.1.
- Thông báo tài khoản vừa đăng nhập trên thiết bị khác phải được chuyển tới người dùng sớm nhất có thể.
- Việc mất kết nối realtime phải được phản ánh trong UI và có chiến lược reconnect an toàn, không tạo nhiều kết nối song song hoặc gửi trùng tin nhắn.

### 15.7. Màu sắc và quản lý giao diện

- Không gán màu rải rác trong widget hoặc đặt màu theo tên tùy ý.
- Tất cả mã màu cụ thể phải được lưu tập trung trong một file/theme duy nhất để quản lý.
- Widget chỉ tham chiếu token màu/theme đã khai báo; theme chủ đạo vẫn là đỏ và trắng theo nhận diện Đại học Bách khoa Hà Nội.

### 15.8. Kiểm tra trùng lặp và kiểm soát AI

- Hệ thống kiểm tra trùng lặp phải so khớp cả văn bản lẫn hình ảnh/biểu đồ để phát hiện câu hỏi sao chép dù nội dung hoặc vị trí thành phần đã bị xáo trộn.
- Kiểm tra ảnh/diagram không được chỉ dựa vào tên file hoặc hash byte tuyệt đối; cần cơ chế nhận diện tương đồng phù hợp ở backend, ví dụ pHash kết hợp các tín hiệu khác theo thiết kế đã thống nhất.
- Chức năng AI chỉnh sửa đề phải có lớp kiểm soát ảo giác rule-based dựa trên framework Hou25 do giảng viên yêu cầu, nhằm hạn chế nội dung sai lệch.
- Client chỉ hiển thị kết quả và trạng thái kiểm tra theo contract; logic matching và kiểm soát ảo giác chính thuộc backend.

### 15.9. Điểm ưu tiên cần xác nhận

- Mục 15.8 mô tả kiểm tra trùng ảnh/diagram và kiểm soát ảo giác như yêu cầu bắt buộc.
- Phân loại MoSCoW ở mục 12 lại xếp pHash và BTPROP hallucination check vào `Could-have`.
- Trước khi chốt phạm vi milestone hoặc tiêu chí nghiệm thu, phải xác nhận với giảng viên hai chức năng này là bắt buộc trong bản nộp hay chỉ là mục tiêu A+. Không được tự ý bỏ hoặc tự ý nâng phạm vi mà không ghi nhận quyết định.
