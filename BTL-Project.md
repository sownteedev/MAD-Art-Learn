# BÁO CÁO BTL - ỨNG DỤNG HỖ TRỢ HỌC NGHỆ THUẬT VÀ SÁNG TẠO

## 1. TỔNG QUAN DỰ ÁN

**Tên dự án:** Ứng dụng hỗ trợ học nghệ thuật và sáng tạo: Hướng dẫn vẽ, làm thủ công và các hoạt động sáng tạo khác

**Loại ứng dụng:** Mobile Application (Ứng dụng di động đa nền tảng)

**Mục tiêu:** Xây dựng một nền tảng di động toàn diện giúp người dùng học, thực hành và chia sẻ các kỹ năng nghệ thuật và sáng tạo, từ cơ bản đến nâng cao.

---

## 2. CÁC CHỨC NĂNG CƠ BẢN

### 2.1. Quản lý Người dùng và Xác thực

- **Đăng ký/Đăng nhập:**
    - Đăng ký bằng email và mật khẩu
    - Đăng nhập bằng email/mật khẩu
    - Lưu trạng thái đăng nhập (Remember me)
- **Quản lý hồ sơ:**
    - Xem và chỉnh sửa thông tin cá nhân (tên, email, mô tả)
    - Upload và thay đổi avatar
    - Đổi mật khẩu
- **Quên mật khẩu:**
    - Khôi phục mật khẩu qua email (đơn giản)

### 2.2. Hướng Dẫn Vẽ và Làm Thủ Công

- **Danh sách bài hướng dẫn:**
    - Hiển thị danh sách bài hướng dẫn
    - Phân loại theo chủ đề cơ bản (Vẽ, Thủ công)
    - Tìm kiếm bài hướng dẫn theo từ khóa
- **Chi tiết bài hướng dẫn:**
    - Hình ảnh minh họa từng bước
    - Mô tả hướng dẫn chi tiết
    - Danh sách vật liệu cần thiết
    - Đánh giá và bình luận từ người dùng
- **Yêu thích:**
    - Lưu bài hướng dẫn yêu thích
    - Xem danh sách bài đã lưu

### 2.3. Bộ Công Cụ Nghệ Thuật (Art Studio) - Đơn giản

- **Công cụ vẽ cơ bản:**
    - Bút vẽ với 3-4 kích thước khác nhau
    - Bút chì
    - Công cụ tẩy
- **Quản lý màu sắc:**
    - Bảng màu cơ bản (12-16 màu)
    - Công cụ chọn màu đơn giản (Color Picker)
- **Lưu và xuất:**
    - Lưu tác phẩm với tên
    - Xuất ảnh dạng PNG/JPG
    - Chia sẻ tác phẩm

### 2.4. Chia Sẻ Tác Phẩm và Cộng Đồng

- **Gallery cá nhân:**
    - Xem danh sách tác phẩm của mình
    - Upload tác phẩm (từ Art Studio hoặc từ thư viện)
    - Thêm mô tả cho tác phẩm
    - Xóa tác phẩm
- **Feed cộng đồng:**
    - Xem tác phẩm từ người dùng khác
    - Like và Comment tác phẩm
    - Xem profile người dùng khác
- **Tìm kiếm:**
    - Tìm kiếm tác phẩm theo từ khóa
    - Tìm kiếm người dùng

### 2.5. Thông Báo và Cài Đặt

- **Thông báo:**
    - Thông báo khi có người like/comment tác phẩm
    - Thông báo khi có bình luận mới
- **Cài đặt:**
    - Đăng xuất tài khoản
    - Xóa tài khoản

---

## 3. CÁC CHỨC NĂNG AI (Tùy chọn - Đơn giản)

### 3.1. AI Gợi ý Màu Sắc (Tùy chọn)

- **Gợi ý màu sắc cơ bản:**
    - Gợi ý màu sắc phù hợp dựa trên màu đã chọn
    - Bảng màu gợi ý theo chủ đề (ví dụ: màu tự nhiên, màu pastel)

### 3.2. AI Nhận Diện Đối Tượng (Tùy chọn)

- **Nhận diện đơn giản:**
    - Sử dụng ML Kit để nhận diện đối tượng cơ bản trong ảnh
    - Gợi ý tên đối tượng để người dùng tìm bài hướng dẫn liên quan

**Lưu ý:** Các tính năng AI là tùy chọn, có thể bỏ qua nếu không đủ thời gian hoặc tài nguyên.

---

## 4. CÁC ACTORS CỦA HỆ THỐNG

### 4.1. Người Dùng Thường (User)

- **Mô tả:** Người dùng chính của ứng dụng, sử dụng để học và thực hành nghệ thuật
- **Quyền hạn:**
    - Đăng ký, đăng nhập tài khoản
    - Xem bài hướng dẫn
    - Sử dụng bộ công cụ nghệ thuật
    - Tạo và chia sẻ tác phẩm
    - Tương tác với cộng đồng (like, comment)
    - Tìm kiếm tác phẩm và người dùng

### 4.2. Quản Trị Viên (Administrator)

- **Mô tả:** Người quản lý hệ thống và nội dung
- **Quyền hạn:**
    - Quản lý người dùng (xem, khóa, xóa tài khoản)
    - Quản lý nội dung (bài hướng dẫn, tác phẩm)
    - Xem thống kê hệ thống cơ bản

---

## 5. CÔNG NGHỆ SỬ DỤNG ĐỂ PHÁT TRIỂN ỨNG DỤNG

### 5.1. Frontend (Mobile App - Flutter)

- **Framework:**
    - **Flutter** - Framework đa nền tảng (iOS & Android) của Google
- **Ngôn ngữ lập trình:**
    - **Dart** - Ngôn ngữ chính của Flutter
- **Architecture Pattern:**
    - **Provider** hoặc **Bloc** - State management
    - **MVVM (Model-View-ViewModel)** - Kiến trúc được khuyến nghị
- **Flutter Packages cơ bản:**
    - **http** hoặc **dio** - HTTP client cho REST API calls
    - **provider** hoặc **flutter_bloc** - State management
    - **shared_preferences** - Local storage (lưu trữ offline)
    - **sqflite** - Local SQLite database (nếu cần)
    - **cached_network_image** - Image loading và caching
    - **image_picker** - Chọn ảnh từ thư viện hoặc camera
    - **flutter_native_splash** - Splash screen
- **Navigation:**
    - **go_router** hoặc **flutter_navigation** - Điều hướng giữa các màn hình
- **UI Libraries:**
    - **Material Design** - UI components của Google
    - **Cupertino** - iOS-style components

### 5.2. Backend (Node.js với NestJS)

- **Framework:**
    - **NestJS** - Progressive Node.js framework (TypeScript-based)
    - **Node.js** - Runtime environment
- **Ngôn ngữ lập trình:**
    - **TypeScript** - Ngôn ngữ chính
- **ORM/Database Access:**
    - **TypeORM** - ORM cho TypeScript/JavaScript (recommended với NestJS)
    - Hoặc **Prisma** - Modern ORM (alternative)
    - Hoặc **Sequelize** - SQL ORM
- **Cơ sở dữ liệu (Recommend):**
    - **PostgreSQL** (Đề xuất chính) ⭐
        - Database quan hệ mạnh mẽ, miễn phí, open source
        - Phù hợp cho dự án học và production
        - Hỗ trợ tốt với TypeORM và Prisma
        - Có thể dùng free tier trên cloud:
            - **Supabase** - PostgreSQL với REST API tự động (recommended cho học)
            - **Railway** - Free tier 500MB
            - **Render** - Free tier với giới hạn
            - **Neon** - Serverless PostgreSQL free tier
        - Setup local: Dùng Docker hoặc cài trực tiếp
- **Authentication & Security:**
    - **@nestjs/jwt** - JWT authentication
    - **@nestjs/passport** - Authentication strategies
    - **bcrypt** - Password hashing
    - **class-validator** - Input validation
- **File Storage:**
    - **Local Storage** - Lưu trữ file trên server (đơn giản)
- **API Documentation:**
    - **Swagger/OpenAPI** - Tự động generate API docs
    - **@nestjs/swagger** - Swagger integration cho NestJS

### 5.3. AI/ML Services (Tùy chọn)

- **ML Kit for Flutter** - Google's ML SDK cho mobile (miễn phí)
    - Image labeling (nhận diện đối tượng cơ bản)
- **TensorFlow Lite** - Chạy model AI trên mobile

### 5.4. Development Tools

- **IDE:**
    - **VS Code** - IDE được khuyến nghị cho Flutter và NestJS
    - **Android Studio** - Alternative cho Flutter
    - **WebStorm** - Alternative cho NestJS
- **Version Control:**
    - **Git** với **GitHub** hoặc **GitLab**
- **Package Managers:**
    - **npm** hoặc **yarn** - Cho Node.js/NestJS
    - **pub** - Cho Flutter/Dart
- **Testing:**
    - **Jest** - Unit testing cho NestJS
    - **flutter_test** - Unit testing cho Flutter
    - **Integration Test** - Flutter integration testing

---

## 6. API BÊN NGOÀI (Nếu có)

### 6.1. Cloud Storage (Tùy chọn)

- **Firebase Storage** (Miễn phí, dễ sử dụng)
    - Upload và lưu trữ hình ảnh
    - CDN delivery tự động

### 6.2. AI/ML Services (Tùy chọn)

- **ML Kit for Firebase** (Miễn phí)
    - Image labeling - Nhận diện đối tượng trong ảnh

**Lưu ý:** Các API bên ngoài là tùy chọn. Có thể lưu trữ file trên server local và bỏ qua các tính năng AI nếu không cần thiết.

## 7. BẢN PHÂN CÔNG CÔNG VIỆC CỦA TỪNG CÁ NHÂN

**Hướng dẫn:** Đánh dấu (✓) hoặc điền tên thành viên vào cột "Người phụ trách" cho từng tính năng.

| STT                            | Tính Năng                | Backend API                              | Frontend (Flutter)          | Người phụ trách |
| ------------------------------ | ------------------------ | ---------------------------------------- | --------------------------- | --------------- |
| **A. QUẢN LÝ NGƯỜI DÙNG**      |
| A1                             | Đăng ký/Đăng nhập        | POST /api/auth/register, /api/auth/login | Màn hình đăng ký/đăng nhập  |                 |
| A2                             | Lưu trạng thái đăng nhập | -                                        | SharedPreferences lưu token |                 |
| A3                             | Xem/Chỉnh sửa Profile    | GET/PUT /api/users/profile               | Màn hình Profile            |                 |
| A4                             | Upload avatar            | POST /api/users/avatar                   | Upload ảnh từ image_picker  |                 |
| A5                             | Đăng xuất                | POST /api/auth/logout                    | Nút đăng xuất               |                 |
| **B. BÀI HƯỚNG DẪN**           |
| B1                             | Danh sách bài hướng dẫn  | GET /api/tutorials                       | Màn hình danh sách Tutorial |                 |
| B2                             | Tìm kiếm bài hướng dẫn   | GET /api/tutorials?search=...            | SearchBar                   |                 |
| B3                             | Chi tiết bài hướng dẫn   | GET /api/tutorials/:id                   | Màn hình chi tiết Tutorial  |                 |
| B4                             | Lưu bài yêu thích        | POST/DELETE /api/tutorials/:id/favorite  | Nút "Yêu thích"             |                 |
| **C. ART STUDIO (CÔNG CỤ VẼ)** |
| C1                             | Canvas vẽ                | -                                        | CustomPainter widget        |                 |
| C2                             | Công cụ vẽ (bút, tẩy)    | -                                        | UI buttons + drawing logic  |                 |
| C3                             | Bảng màu + Color Picker  | -                                        | Color palette UI            |                 |
| C4                             | Lưu tác phẩm             | POST /api/artworks                       | Upload từ Art Studio        |                 |
| C5                             | Xuất tác phẩm (PNG/JPG)  | -                                        | Export image function       |                 |
| **D. GALLERY VÀ CỘNG ĐỒNG**    |
| D1                             | Gallery cá nhân          | GET /api/users/artworks                  | Màn hình Gallery cá nhân    |                 |
| D2                             | Upload tác phẩm          | POST /api/artworks                       | Upload từ image_picker      |                 |
| D3                             | Feed cộng đồng           | GET /api/artworks/feed                   | Màn hình Feed cộng đồng     |                 |
| D4                             | Like/Unlike tác phẩm     | POST/DELETE /api/artworks/:id/like       | Nút Like                    |                 |
| D5                             | Comment tác phẩm         | POST /api/artworks/:id/comments          | Form comment                |                 |
| D6                             | Xem comments             | GET /api/artworks/:id/comments           | Danh sách comments          |                 |
| D7                             | Tìm kiếm tác phẩm        | GET /api/artworks?search=...             | SearchBar                   |                 |
| **E. KHÁC**                    |
| E1                             | Setup database           | Database migration                       | -                           |                 |
| E2                             | Error handling           | Error responses                          | Error UI                    |                 |
| E3                             | Loading states           | -                                        | Loading indicators          |                 |

**Ghi chú:**

- Ưu tiên các tính năng từ A đến D trước
- Các tính năng AI và Admin là tùy chọn, có thể bỏ qua

---

## 8. KẾT LUẬN

Ứng dụng hỗ trợ học nghệ thuật và sáng tạo là một dự án phù hợp cho môn học Mobile Application Development. Dự án tập trung vào các tính năng cốt lõi, sử dụng các công nghệ hiện đại và phổ biến: Flutter cho mobile app và NestJS cho backend.

Với việc phân công công việc rõ ràng cho 4 thành viên và timeline 8 tuần, nhóm có thể hoàn thành một ứng dụng di động hoàn chỉnh với các chức năng cơ bản: quản lý người dùng, xem bài hướng dẫn, công cụ vẽ đơn giản, và chia sẻ tác phẩm với cộng đồng. Mỗi thành viên sẽ phụ trách một phần cụ thể của dự án, đảm bảo công việc được phân bổ đều và hiệu quả.

Các tính năng AI và API bên ngoài là tùy chọn, có thể bỏ qua hoặc thêm vào sau nếu có thời gian và tài nguyên.

---

**Lưu ý:**

- Tài liệu này đã được rút gọn phù hợp với project học trên trường
- Các tính năng AI và API bên ngoài là tùy chọn
- Có thể điều chỉnh số lượng tính năng tùy theo khả năng và thời gian của nhóm

---

## 9. THIẾT KẾ CƠ SỞ DỮ LIỆU (DATABASE DESIGN)

### 9.1. Mục tiêu thiết kế DB

- Đáp ứng đầy đủ chức năng cốt lõi của ứng dụng: xác thực, bài hướng dẫn, art studio, gallery, cộng đồng.
- Dữ liệu có tính quan hệ rõ ràng, tránh trùng lặp, dễ mở rộng thêm tính năng AI/Admin sau này.
- Tối ưu cho stack NestJS + PostgreSQL (hỗ trợ transaction, index, foreign key).

### 9.2. Mô hình dữ liệu tổng thể

Hệ thống sử dụng mô hình quan hệ, nhóm thực thể chính:

- **Người dùng:** `users`
- **Nội dung học tập:** `tutorials`, `tutorial_steps`, `materials`
- **Tương tác học tập:** `tutorial_favorites`, `tutorial_reviews`
- **Tác phẩm cộng đồng:** `artworks`, `artwork_likes`, `artwork_comments`
- **Thông báo:** `notifications`

Luồng quan hệ chính:

- Một `user` có nhiều `artworks`, `comments`, `likes`, `notifications`.
- Một `tutorial` có nhiều `tutorial_steps`, `materials`, `reviews`.
- Quan hệ yêu thích tutorial là N-N giữa `users` và `tutorials` thông qua `tutorial_favorites`.
- Quan hệ like artwork là N-N giữa `users` và `artworks` thông qua `artwork_likes`.

### 9.3. Thiết kế bảng chi tiết

#### 1) Bảng `users`

- `id` (PK, UUID)
- `email` (UNIQUE, NOT NULL)
- `password_hash` (NOT NULL)
- `full_name` (NOT NULL)
- `avatar_url` (NULL)
- `bio` (NULL)
- `role` (DEFAULT 'user') // user, admin
- `is_active` (DEFAULT true)
- `created_at`, `updated_at`

#### 2) Bảng `tutorials`

- `id` (PK, UUID)
- `title` (NOT NULL)
- `slug` (UNIQUE)
- `category` (NOT NULL) // drawing, craft
- `description` (NOT NULL)
- `thumbnail_url` (NULL)
- `difficulty_level` (NULL) // beginner, intermediate, advanced
- `created_by` (FK -> users.id, NULL nếu seed data)
- `created_at`, `updated_at`

#### 3) Bảng `tutorial_steps`

- `id` (PK, UUID)
- `tutorial_id` (FK -> tutorials.id, NOT NULL)
- `step_order` (NOT NULL)
- `title` (NOT NULL)
- `content` (NOT NULL)
- `image_url` (NULL)
- `created_at`, `updated_at`

Ràng buộc:

- UNIQUE (`tutorial_id`, `step_order`) để không trùng thứ tự bước.

#### 4) Bảng `materials`

- `id` (PK, UUID)
- `tutorial_id` (FK -> tutorials.id, NOT NULL)
- `name` (NOT NULL)
- `quantity` (NULL)
- `note` (NULL)
- `created_at`, `updated_at`

#### 5) Bảng `tutorial_favorites`

- `user_id` (FK -> users.id, NOT NULL)
- `tutorial_id` (FK -> tutorials.id, NOT NULL)
- `created_at`

Khóa chính tổng hợp:

- PK (`user_id`, `tutorial_id`)

#### 6) Bảng `tutorial_reviews`

- `id` (PK, UUID)
- `tutorial_id` (FK -> tutorials.id, NOT NULL)
- `user_id` (FK -> users.id, NOT NULL)
- `rating` (INT, CHECK 1..5)
- `comment` (NULL)
- `created_at`, `updated_at`

Ràng buộc:

- UNIQUE (`tutorial_id`, `user_id`) để mỗi user chỉ đánh giá 1 lần/tutorial.

#### 7) Bảng `artworks`

- `id` (PK, UUID)
- `user_id` (FK -> users.id, NOT NULL)
- `title` (NOT NULL)
- `description` (NULL)
- `image_url` (NOT NULL)
- `source_type` (DEFAULT 'upload') // upload, studio
- `is_public` (DEFAULT true)
- `created_at`, `updated_at`

#### 8) Bảng `artwork_likes`

- `user_id` (FK -> users.id, NOT NULL)
- `artwork_id` (FK -> artworks.id, NOT NULL)
- `created_at`

Khóa chính tổng hợp:

- PK (`user_id`, `artwork_id`)

#### 9) Bảng `artwork_comments`

- `id` (PK, UUID)
- `artwork_id` (FK -> artworks.id, NOT NULL)
- `user_id` (FK -> users.id, NOT NULL)
- `content` (NOT NULL)
- `created_at`, `updated_at`

#### 10) Bảng `notifications`

- `id` (PK, UUID)
- `receiver_id` (FK -> users.id, NOT NULL)
- `actor_id` (FK -> users.id, NULL)
- `type` (NOT NULL) // like_artwork, comment_artwork, system
- `title` (NOT NULL)
- `message` (NOT NULL)
- `entity_type` (NULL) // artwork, tutorial
- `entity_id` (NULL)
- `is_read` (DEFAULT false)
- `created_at`

### 9.4. Chỉ mục (Index) đề xuất

- `users(email)` UNIQUE index.
- `tutorials(category)`, `tutorials(title)` để lọc và tìm kiếm.
- `artworks(user_id, created_at DESC)` cho gallery cá nhân.
- `artworks(is_public, created_at DESC)` cho feed cộng đồng.
- `artwork_comments(artwork_id, created_at ASC)` để load comment theo tác phẩm.
- `notifications(receiver_id, is_read, created_at DESC)` cho màn hình thông báo.

### 9.5. Quy tắc toàn vẹn dữ liệu

- Dùng `ON DELETE CASCADE` cho:
    - `tutorial_steps`, `materials`, `tutorial_reviews` khi xóa `tutorial`.
    - `artwork_likes`, `artwork_comments` khi xóa `artwork`.
- Dùng `ON DELETE RESTRICT` hoặc `SET NULL` phù hợp cho `users` (tránh mất lịch sử hệ thống ngoài ý muốn).
- Các bảng tương tác N-N dùng khóa chính tổng hợp để chống trùng dữ liệu like/favorite.

---

## 10. THIẾT KẾ DB CHO CHỨC NĂNG CÁ NHÂN THỰC HIỆN

### 10.1. Chức năng cá nhân được chọn

**Module cá nhân:** Gallery và Cộng đồng (Upload tác phẩm, Feed, Like, Comment).

Mục tiêu:

- Người dùng đăng tác phẩm từ Art Studio hoặc thư viện ảnh.
- Người dùng khác xem feed, like và bình luận.
- Hệ thống tạo thông báo cho chủ tác phẩm khi có tương tác.

### 10.2. Bảng sử dụng trực tiếp trong module cá nhân

- `artworks`
- `artwork_likes`
- `artwork_comments`
- `notifications`
- `users` (tham chiếu thông tin tác giả/người tương tác)

### 10.3. Quan hệ dữ liệu trong chức năng cá nhân

- `users (1) - (N) artworks`
- `users (N) - (N) artworks` qua `artwork_likes`
- `artworks (1) - (N) artwork_comments`
- `users (1) - (N) artwork_comments`
- `artwork_likes` hoặc `artwork_comments` phát sinh bản ghi trong `notifications`

### 10.4. Luồng dữ liệu theo API (module cá nhân)

1. **Upload tác phẩm** (`POST /api/artworks`)
    - Ghi vào `artworks`: `user_id`, `title`, `description`, `image_url`, `source_type`.

2. **Xem feed cộng đồng** (`GET /api/artworks/feed`)
    - Đọc từ `artworks` với `is_public = true`, join `users` để hiển thị tên/avatar.

3. **Like tác phẩm** (`POST /api/artworks/:id/like`)
    - Insert `artwork_likes` nếu chưa tồn tại.
    - Tạo `notifications` cho chủ bài (nếu người like khác chủ bài).

4. **Bỏ like** (`DELETE /api/artworks/:id/like`)
    - Xóa bản ghi trong `artwork_likes`.

5. **Bình luận** (`POST /api/artworks/:id/comments`)
    - Insert `artwork_comments`.
    - Tạo `notifications` cho chủ bài.

6. **Xem bình luận** (`GET /api/artworks/:id/comments`)
    - Query `artwork_comments` theo `artwork_id`, sort tăng dần theo thời gian.

### 10.5. Ràng buộc nghiệp vụ quan trọng

- Mỗi user chỉ được like 1 lần cho 1 artwork (PK tổng hợp).
- Không cho tạo notification tự tương tác (user tự like/comment bài của chính mình có thể bỏ qua thông báo).
- Khi xóa artwork, toàn bộ like/comment liên quan bị xóa theo cascade.
- Chỉ feed công khai mới hiển thị ở cộng đồng (`is_public = true`).

### 10.6. Đoạn SQL minh họa cho module cá nhân (rút gọn)

```sql
CREATE TABLE artworks (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES users(id),
  title VARCHAR(255) NOT NULL,
  description TEXT,
  image_url TEXT NOT NULL,
  source_type VARCHAR(20) DEFAULT 'upload',
  is_public BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE artwork_likes (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  artwork_id UUID NOT NULL REFERENCES artworks(id) ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT NOW(),
  PRIMARY KEY (user_id, artwork_id)
);

CREATE TABLE artwork_comments (
  id UUID PRIMARY KEY,
  artwork_id UUID NOT NULL REFERENCES artworks(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
```

---

## 11. TỔNG HỢP NỘP FILE WORK/PDF

### 11.1. Nội dung cần có trong file nộp

- Mô tả mô hình dữ liệu tổng thể (mục 9).
- Thiết kế DB cho chức năng cá nhân (mục 10).
- Hình ERD (có thể vẽ bằng draw.io, dbdiagram, Lucidchart).
- Danh sách bảng, khóa chính/khóa ngoại, ràng buộc chính.
- Luồng API chính đi qua các bảng dữ liệu.

### 11.2. Gợi ý bố cục PDF để nộp

1. Trang bìa (tên môn, tên đề tài, thành viên).
2. Giới thiệu ngắn về ứng dụng.
3. Thiết kế DB tổng thể.
4. Thiết kế DB chức năng cá nhân.
5. Kết luận.

### 11.3. Kết luận phần CSDL

Thiết kế cơ sở dữ liệu trên đã bao phủ các yêu cầu chức năng chính của ứng dụng học nghệ thuật và sáng tạo, đảm bảo tính nhất quán dữ liệu, dễ mở rộng và phù hợp để triển khai với NestJS + PostgreSQL. Phần chức năng cá nhân (Gallery & Cộng đồng) đã được đặc tả rõ bảng dữ liệu, quan hệ, ràng buộc và luồng xử lý để phục vụ lập trình backend/frontend và nghiệm thu báo cáo.
