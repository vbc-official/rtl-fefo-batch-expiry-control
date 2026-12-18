# Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO

> **Nhóm chuyên môn:** Bán lẻ, POS, Kho vận & Chuỗi cung ứng | **Kho độc lập:** `vbc-official/rtl-fefo-batch-expiry-control` | **Giấy phép:** MIT

Thiết lập quy trình quản lý mã lô (Batch/Lot) và hạn sử dụng (EXP) theo nguyên tắc FEFO (Hết hạn trước xuất trước) hoặc FIFO (Nhập trước xuất trước), giúp giảm tỷ lệ hàng cận date và hủy hàng quá hạn.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Kinh doanh các mặt hàng có hạn sử dụng như thực phẩm, đồ uống, mỹ phẩm, dược phẩm, thực phẩm chức năng, hóa chất.
- Thường xuyên phát hiện hàng hết hạn nằm ở góc trong cùng của kệ hoặc khách hàng khiếu nại nhận được hàng cận date.
- Cần truy xuất nguồn gốc nhanh chóng theo số lô sản xuất khi có yêu cầu thu hồi sản phẩm từ nhà sản xuất hoặc cơ quan quản lý.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `rtl-fefo-batch-expiry-control` để thực hiện: Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Kiểm soát lô sản xuất, hạn sử dụng theo nguyên tắc FEFO/FIFO."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Luật An toàn thực phẩm 55/2010/QH12 và Nghị định 43/2017/NĐ-CP (sửa đổi bởi Nghị định 111/2021/NĐ-CP) về ghi nhãn ngày sản xuất, hạn sử dụng bắt buộc.
- Tiêu chuẩn thực hành tốt phân phối/bảo quản (GDP/GSP) đối với dược phẩm, mỹ phẩm và tiêu chuẩn HACCP/ISO 22000 đối với thực phẩm.
- Chuẩn mực kế toán VAS 02 (phương pháp tính giá xuất kho Nhập trước - Xuất trước FIFO và trích lập dự phòng hàng hết hạn).

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Danh mục SKU quản lý theo Lô/Date** | Danh sách sản phẩm có hạn sử dụng, tổng vòng đời sản phẩm (Shelf Life - SL) từ NSX đến HSD. |
| **Chính sách tuổi đời tối thiểu** | Quy định % hạn sử dụng tối thiểu còn lại khi nhập kho (ví dụ >= 70% SL) và khi xuất bán cho khách (>= 50% SL). |
| **Phần mềm WMS/POS hỗ trợ Lot/EXP** | Khả năng nhập trường Số lô (Batch) và Ngày hết hạn (EXP) khi tạo phiếu nhập và gợi ý vị trí khi xuất. |
| **Khu vực cách ly hàng cận date** | Kệ/ô riêng biệt dành cho hàng sắp hết hạn (Near-expiry) và hàng đã hết hạn chờ hủy (Expired Quarantine). |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Danh mục SKU quản lý theo Lô/Date": "<Danh sách sản phẩm có hạn sử dụng, tổng vòng đời>",
  "Chính sách tuổi đời tối thiểu": "<Quy định % hạn sử dụng tối thiểu còn lại khi nhậ>",
  "Phần mềm WMS/POS hỗ trợ Lot/EXP": "<Khả năng nhập trường Số lô (Batch) và Ngày hết h>",
  "Khu vực cách ly hàng cận date": "<Kệ/ô riêng biệt dành cho hàng sắp hết hạn (Near->"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Kiểm soát hạn sử dụng ngay tại cổng nhập kho (Inbound QC)
  - Đo kiểm ngày sản xuất (NSX) và hạn sử dụng (HSD) của từng lô hàng khi nhận từ NCC; từ chối nhập nếu tuổi đời còn lại thấp hơn ngưỡng quy định (thường < 70%).
  - Ghi nhận chính xác Mã lô (Batch/Lot) và HSD lên phần mềm; không gộp chung 2 lô khác hạn sử dụng vào cùng một mã lô trên hệ thống.

### Bước 2: Sắp xếp lưu trữ và dán nhãn nhận diện trực quan (Put-away)
  - Dán nhãn màu phân biệt theo tháng/quý hết hạn lên thùng carton (Color Coding) để nhân viên dễ nhận biết bằng mắt thường.
  - Sắp xếp hàng mới nhập (date xa) vào phía sau hoặc tầng trên, đẩy hàng date gần ra phía trước hoặc tầng lấy hàng (Pick face).

### Bước 3: Thực thi xuất kho theo quy tắc FEFO/FIFO
  - Cấu hình phần mềm POS/WMS bắt buộc gợi ý xuất từ vị trí/lô có HSD gần nhất (FEFO) hoặc ngày nhập cũ nhất (FIFO).
  - Yêu cầu nhân viên soạn hàng quét mã vạch lô/vị trí để hệ thống xác nhận đúng lô cần xuất, chặn xuất nhầm lô mới.

### Bước 4: Cảnh báo sớm hàng cận date (Near-expiry Alert)
  - Thiết lập báo cáo cảnh báo tự động theo các mốc (ví dụ: còn 90 ngày, 60 ngày, 30 ngày trước HSD).
  - Chuyển thông tin danh sách hàng cận date sang bộ phận Marketing/Bán hàng để chạy chương trình giảm giá, tặng kèm hoặc combo xả hàng kịp thời.

### Bước 5: Cách ly và tiêu hủy hàng quá hạn đúng quy định
  - Ngay khi hàng chạm ngưỡng ngừng bán (ví dụ còn < 15-30 ngày tùy ngành) hoặc hết hạn, chuyển ngay sang khu vực cách ly (Quarantine), khóa xuất bán trên hệ thống.
  - Lập Hội đồng kiểm kê, Biên bản tiêu hủy hàng hết hạn kèm hình ảnh/hóa đơn dịch vụ tiêu hủy để làm căn cứ hạch toán chi phí hợp lệ.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Tỷ lệ tuổi đời sản phẩm còn lại (% Remaining Shelf Life): %RSL = ((HSD - Ngày hiện tại) / (HSD - NSX)) * 100%.
- Quy tắc 3 ngưỡng FEFO chuẩn: Nhập kho yêu cầu %RSL >= 70%; Xuất bán kênh hiện đại/TMĐT yêu cầu %RSL >= 50%; Dưới 30% kích hoạt cảnh báo xả hàng; 0% (hoặc dưới ngưỡng an toàn) bắt buộc khóa bán và hủy.
- Nguyên tắc lưu trữ: Một vị trí (Bin) chỉ chứa một SKU thuộc một Lô/HSD duy nhất tại một thời điểm (Single Lot per Bin) nếu không có vách ngăn rõ ràng.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Cho phép nhập chung nhiều lô có hạn sử dụng khác nhau vào một mã SKU không tách Lot dẫn đến hệ thống không thể điều phối FEFO.
- [!] Nhân viên lấy hàng mới ở thùng ngoài cùng cho tiện tay thay vì lấy hàng cũ bên trong, tạo ra 'hàng chết' ở đáy kệ.
- [!] Bán hàng cận date cho khách hàng TMĐT mà không thông báo trước gây đánh giá 1 sao, hoàn hàng và mất uy tín thương hiệu.

### Checklist đầu ra bắt buộc
- [ ] Quy trình SOP kiểm soát nhập - lưu trữ - xuất kho theo FEFO/FIFO.
- [ ] Bảng quy định ngưỡng %RSL nhập kho, xuất bán và xả hàng cho từng nhóm sản phẩm.
- [ ] Mẫu báo cáo cảnh báo hàng cận date theo tuần (mốc 90 - 60 - 30 ngày).
- [ ] Biểu mẫu Biên bản cách ly và tiêu hủy hàng quá hạn phục vụ kế toán thuế.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/rtl-fefo-batch-expiry-control.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\rtl-fefo-batch-expiry-control` (Windows) hoặc `~/.gemini/config/plugins/rtl-fefo-batch-expiry-control` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/rtl-fefo-batch-expiry-control/` vào `.agents/skills/rtl-fefo-batch-expiry-control` hoặc `.claude/skills/rtl-fefo-batch-expiry-control`.

### Cấu trúc tệp trong Repository
```text
rtl-fefo-batch-expiry-control/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/rtl-fefo-batch-expiry-control/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
