# HƯỚNG DẪN THIẾT KẾ FIGMA CHO ỨNG DỤNG HỌC NGHỆ THUẬT

## 📱 DANH SÁCH MÀN HÌNH CẦN THIẾT KẾ

### **A. MÀN HÌNH XÁC THỰC & KHỞI ĐỘNG**

1. **Splash Screen**
   - Logo ứng dụng
   - Loading indicator
   - Màu nền chủ đạo

2. **Onboarding (Tùy chọn)**
   - 2-3 màn hình giới thiệu tính năng chính
   - Nút "Bắt đầu" / "Bỏ qua"

3. **Đăng nhập (Login)**
   - Input email
   - Input mật khẩu
   - Nút "Đăng nhập"
   - Link "Quên mật khẩu?"
   - Link "Chưa có tài khoản? Đăng ký"
   - Checkbox "Ghi nhớ đăng nhập"

4. **Đăng ký (Register)**
   - Input tên hiển thị
   - Input email
   - Input mật khẩu
   - Input xác nhận mật khẩu
   - Nút "Đăng ký"
   - Link "Đã có tài khoản? Đăng nhập"

5. **Quên mật khẩu (Forgot Password)**
   - Input email
   - Nút "Gửi email khôi phục"
   - Link "Quay lại đăng nhập"

---

### **B. MÀN HÌNH CHÍNH (Bottom Navigation)**

6. **Home/Dashboard**
   - Header: Logo/Tên app, icon thông báo, icon profile
   - Search bar
   - Banner/Carousel (tùy chọn)
   - Danh mục: "Bài hướng dẫn", "Tác phẩm nổi bật"
   - Grid/List bài hướng dẫn mới
   - Bottom Navigation Bar (5 tabs: Home, Tutorial, Art Studio, Gallery, Profile)

7. **Màn hình Bài hướng dẫn (Tutorial List)**
   - Header với search bar
   - Filter/Tab: "Tất cả", "Vẽ", "Thủ công"
   - Grid/List bài hướng dẫn:
     - Thumbnail ảnh
     - Tiêu đề
     - Tác giả/người đăng
     - Số lượt yêu thích
     - Icon yêu thích
   - Pull to refresh

8. **Chi tiết Bài hướng dẫn (Tutorial Detail)**
   - Header: Nút back, icon share, icon yêu thích
   - Ảnh cover lớn
   - Tiêu đề
   - Tác giả + avatar
   - Mô tả ngắn
   - Tab: "Hướng dẫn", "Vật liệu", "Bình luận"
   - Phần hướng dẫn từng bước:
     - Số bước (Step 1, 2, 3...)
     - Ảnh minh họa
     - Mô tả chi tiết
   - Danh sách vật liệu (bullet list)
   - Section bình luận:
     - Input comment
     - Danh sách comments (avatar, tên, nội dung, thời gian)

---

### **C. ART STUDIO (CÔNG CỤ VẼ)**

9. **Màn hình Art Studio**
   - Canvas vẽ (chiếm 70-80% màn hình)
   - Toolbar phía dưới:
     - Icon bút vẽ (3-4 kích thước)
     - Icon bút chì
     - Icon tẩy
     - Icon undo/redo
     - Icon xóa toàn bộ
   - Bảng màu (12-16 màu) - có thể scroll ngang
   - Color picker button (mở dialog chọn màu)
   - Nút "Lưu" và "Xuất" ở góc trên

10. **Dialog Lưu tác phẩm**
    - Input tên tác phẩm
    - Nút "Lưu" và "Hủy"

11. **Dialog Color Picker**
    - Color wheel hoặc color slider
    - Preview màu đã chọn
    - Nút "Xác nhận"

---

### **D. GALLERY & CỘNG ĐỒNG**

12. **Gallery cá nhân (My Gallery)**
    - Header: "Tác phẩm của tôi"
    - Nút "Upload" (FAB hoặc top right)
    - Grid 2-3 cột hiển thị tác phẩm:
      - Thumbnail ảnh
      - Tên tác phẩm (nếu có)
      - Icon menu (sửa/xóa)

13. **Feed cộng đồng (Community Feed)**
    - Header: "Khám phá"
    - Tab: "Mới nhất", "Phổ biến"
    - List/Grid tác phẩm:
      - Avatar + tên tác giả
      - Ảnh tác phẩm
      - Mô tả ngắn
      - Icon like + số lượt
      - Icon comment + số lượt
      - Icon share
    - Pull to refresh

14. **Chi tiết Tác phẩm (Artwork Detail)**
    - Header: Nút back, icon share
    - Ảnh tác phẩm full screen (có thể zoom)
    - Thông tin tác giả (avatar, tên) - clickable
    - Mô tả tác phẩm
    - Action bar: Like, Comment, Share
    - Section bình luận (giống Tutorial Detail)

15. **Upload tác phẩm**
    - Option: "Từ Art Studio" hoặc "Từ thư viện"
    - Preview ảnh đã chọn
    - Input mô tả
    - Nút "Đăng tải"

16. **Màn hình Tìm kiếm (Search)**
    - Search bar lớn
    - Tab: "Tác phẩm", "Người dùng"
    - Kết quả tìm kiếm:
      - Grid tác phẩm (nếu chọn tab Tác phẩm)
      - List người dùng với avatar + tên (nếu chọn tab Người dùng)

---

### **E. PROFILE & CÀI ĐẶT**

17. **Profile cá nhân**
    - Header: Avatar lớn, nút "Chỉnh sửa"
    - Tên hiển thị
    - Email
    - Mô tả ngắn (bio)
    - Stats: Số tác phẩm, số followers, số following
    - Tab: "Tác phẩm", "Yêu thích"
    - Grid tác phẩm của user

18. **Chỉnh sửa Profile**
    - Input tên
    - Input email
    - Input mô tả
    - Nút "Thay đổi avatar"
    - Nút "Lưu" và "Hủy"

19. **Profile người dùng khác**
    - Tương tự Profile cá nhân
    - Nút "Theo dõi" / "Đang theo dõi" thay vì "Chỉnh sửa"

20. **Màn hình Settings**
    - List items:
      - "Thông báo"
      - "Ngôn ngữ"
      - "Về ứng dụng"
      - "Đăng xuất" (màu đỏ)
      - "Xóa tài khoản" (màu đỏ)

21. **Màn hình Thông báo (Notifications)**
    - List thông báo:
      - Icon loại thông báo (like, comment)
      - Avatar người tương tác
      - Nội dung thông báo
      - Thời gian
      - Badge "Mới" (nếu chưa đọc)

---

## 🎨 HƯỚNG DẪN THIẾT KẾ FIGMA

### **1. Cấu trúc File Figma**

```
📁 Art Learning App Design
├── 📁 01_Design System
│   ├── Colors
│   ├── Typography
│   ├── Icons
│   ├── Buttons
│   └── Components
├── 📁 02_Authentication
│   ├── Splash Screen
│   ├── Login
│   ├── Register
│   └── Forgot Password
├── 📁 03_Main Screens
│   ├── Home
│   ├── Tutorial List
│   ├── Tutorial Detail
│   ├── Art Studio
│   ├── Gallery
│   ├── Feed
│   └── Profile
├── 📁 04_Components
│   ├── Bottom Navigation
│   ├── Card Components
│   ├── Input Fields
│   └── Modals
└── 📁 05_User Flows
    └── User Journey Maps
```

### **2. Design System - Màu sắc**

**Primary Colors:**
- Primary: `#6366F1` (Indigo) - Nút chính, highlights
- Primary Dark: `#4F46E5`
- Primary Light: `#818CF8`

**Secondary Colors:**
- Secondary: `#EC4899` (Pink) - Like, yêu thích
- Accent: `#10B981` (Green) - Success, hoàn thành

**Neutral Colors:**
- Background: `#FFFFFF` (Light mode) / `#1F2937` (Dark mode)
- Surface: `#F9FAFB`
- Text Primary: `#111827`
- Text Secondary: `#6B7280`
- Border: `#E5E7EB`

**Art Studio Colors:**
- Canvas Background: `#FFFFFF`
- Toolbar: `#F3F4F6`
- Color Palette: 12-16 màu cơ bản (đỏ, xanh, vàng, xanh lá, tím, cam, hồng, nâu, đen, trắng, xám...)

### **3. Typography**

**Font Family:** 
- Tiếng Việt: Inter, Roboto, hoặc SF Pro Display
- English: System default

**Font Sizes:**
- H1 (Title): 28px, Bold
- H2 (Section): 24px, SemiBold
- H3 (Subsection): 20px, SemiBold
- Body: 16px, Regular
- Body Small: 14px, Regular
- Caption: 12px, Regular

### **4. Spacing & Layout**

- **Padding:** 16px, 24px, 32px
- **Margin:** 8px, 16px, 24px
- **Border Radius:** 8px (cards), 12px (buttons), 16px (modals)
- **Grid:** 2-3 cột cho gallery, 1 cột cho feed

### **5. Components cần tạo**

1. **Button Styles:**
   - Primary Button (filled)
   - Secondary Button (outlined)
   - Text Button
   - Icon Button

2. **Input Fields:**
   - Text Input
   - Password Input
   - Search Bar
   - Textarea

3. **Cards:**
   - Tutorial Card
   - Artwork Card
   - User Card

4. **Navigation:**
   - Bottom Navigation Bar
   - Top App Bar
   - Tab Bar

5. **Modals:**
   - Color Picker Dialog
   - Save Artwork Dialog
   - Confirmation Dialog

### **6. Responsive Design**

- **Mobile:** 375px (iPhone SE) - 428px (iPhone Pro Max)
- **Tablet:** 768px - 1024px (nếu cần)
- **Breakpoints:** Design cho mobile trước, tablet sau

### **7. Prototyping trong Figma**

- Tạo **interactions** giữa các màn hình:
  - Click button → Navigate to screen
  - Swipe gestures cho gallery
  - Tap để mở modal
- **Auto-animate** cho transitions mượt
