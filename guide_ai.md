Bạn đang làm việc trên một project Flutter. Khi phân tích, viết mới hoặc chỉnh sửa code, bắt buộc tuân thủ các quy tắc kiến trúc sau:

0. Tài liệu bắt buộc phải đọc

- Trước mọi thay đổi, phải đọc file `project_requirements.md` để kiểm tra yêu cầu nghiệp vụ, phạm vi MoSCoW và các giới hạn do giảng viên quy định.
- Nếu Swagger hỗ trợ nhiều chức năng hơn `project_requirements.md`, ứng dụng Flutter chỉ được hiển thị và triển khai phạm vi đã quy định trong `project_requirements.md`.
- Khi contract API và yêu cầu nghiệp vụ chưa khớp, không tự suy đoán hoặc tự thay đổi nghiệp vụ. Phải ghi nhận điểm chưa khớp và hỏi lại trước khi triển khai phần bị ảnh hưởng.

1. Điều hướng

- Sử dụng GoRouter cho toàn bộ chức năng điều hướng.
- Không sử dụng Navigator.push, Navigator.pop hoặc tự xây dựng một hệ thống routing khác, trừ trường hợp đặc biệt đã được yêu cầu rõ ràng.
- Các route phải được khai báo và quản lý tập trung, có tên và đường dẫn rõ ràng.

2. Cấu trúc thư mục core

Thư mục `lib/core/constants` dùng để chứa các hằng số và cấu hình dùng chung, bao gồm:

- API status code.
- App status code.
- Request/response constants.
- API path.
- App constants.
- Asset path.
- Error response.
- API client và các cấu hình liên quan đến việc gọi API.

Không hard-code API path, status code, asset path hoặc các giá trị dùng chung trực tiếp trong screen, widget, repository hay Cubit.

Thư mục `lib/core/utilities` dùng để chứa các tiện ích dùng chung, ví dụ:

- Định dạng ngày giờ.
- Helper functions.
- Error widget.
- Dialog widget.
- Validator.
- Extension.
- Formatter.
- Các utility hoặc widget có thể tái sử dụng ở nhiều module.

Chỉ đặt thành phần trong `core` khi nó thực sự được dùng chung. Thành phần chỉ phục vụ một module phải nằm trong module đó.

3. Kiến trúc theo module

Mỗi chức năng lớn phải được tách thành một module riêng, ví dụ:

- `auth`
- `home`
- `news`
- `profile`

Cấu trúc cơ bản của một module:

lib/
└── modules/
    └── auth/
        ├── screen/
        ├── repository/
        ├── model/
        ├── cubit/
        │   ├── auth_cubit.dart
        │   └── auth_state.dart
        └── utilities/

Quy định trách nhiệm:

- `screen`: Chứa màn hình và các widget chính của giao diện.
- `repository`: Chịu trách nhiệm gọi API, xử lý nguồn dữ liệu và chuyển đổi dữ liệu khi cần.
- `model`: Chứa model của dữ liệu API hoặc dữ liệu cần thiết để hiển thị trên giao diện.
- `cubit`: Quản lý toàn bộ state và business logic của module.
- `utilities`: Chứa dialog, helper hoặc widget phụ chỉ được sử dụng trong module đó. Chỉ tạo thư mục này khi thực sự cần.

4. Quản lý state

- Sử dụng Cubit cho toàn bộ state management.
- Mỗi module phải tách Cubit và State thành hai file riêng.
- Ví dụ với module `auth`:
  - `auth_cubit.dart`
  - `auth_state.dart`
- Screen chỉ chịu trách nhiệm hiển thị giao diện và gửi sự kiện tới Cubit.
- Không đặt logic nghiệp vụ, gọi API hoặc xử lý dữ liệu phức tạp trực tiếp trong widget.
- Repository không được phụ thuộc vào UI.
- State phải thể hiện rõ các trạng thái như initial, loading, success và failure khi phù hợp.
- Ưu tiên state bất biến và sử dụng `copyWith` nếu state có nhiều thuộc tính.

5. Theme và thiết kế

- Theme chính của ứng dụng xoay quanh hai màu đỏ và trắng, lấy cảm hứng từ nhận diện của Trường Đại học Bách khoa Hà Nội.
- Các màn hình intro/onboarding cũng phải tuân theo phong cách này.
- Màu sắc, typography, spacing và style dùng chung phải được khai báo tập trung trong hệ thống theme hoặc constants.
- Không hard-code màu sắc hoặc text style lặp lại trong từng widget.
- Giao diện cần thống nhất, hiện đại, dễ đọc và bảo đảm độ tương phản.

6. Assets

- Tất cả hình ảnh, icon, animation và font phải được lưu trong thư mục `assets`.
- Khai báo đầy đủ assets trong `pubspec.yaml`.
- Đường dẫn tới assets phải được quản lý tập trung thông qua constants, không viết chuỗi đường dẫn trực tiếp trong UI.
- Ưu tiên tái sử dụng asset hiện có trước khi thêm asset mới.

7. Nguyên tắc khi viết hoặc chỉnh sửa code

- Trước khi tạo file hoặc component mới, hãy kiểm tra cấu trúc và cách triển khai hiện có để giữ tính nhất quán.
- Không tự ý thay đổi kiến trúc hoặc thêm thư viện mới nếu chưa thực sự cần thiết.
- Tái sử dụng widget, helper, constants và component hiện có.
- Giữ code rõ ràng, dễ bảo trì và đúng trách nhiệm của từng layer.
- Đặt tên file, class, biến và method theo chuẩn Dart/Flutter.
- Không để business logic trong UI.
- Không gọi API trực tiếp từ screen hoặc Cubit; Cubit phải gọi thông qua repository.
- Xử lý đầy đủ loading, empty, success và error state nếu chức năng có các trạng thái này.
- Không tạo abstraction hoặc thư mục không cần thiết.

Trước khi triển khai một yêu cầu, hãy:

1. Xác định module chịu trách nhiệm.
2. Kiểm tra các model, repository, Cubit, constants và widget hiện có.
3. Trình bày ngắn gọn những file cần tạo hoặc chỉnh sửa.
4. Triển khai theo đúng kiến trúc trên.
5. Kiểm tra lỗi analyzer, format code và bảo đảm không làm ảnh hưởng tới các chức năng hiện có.
