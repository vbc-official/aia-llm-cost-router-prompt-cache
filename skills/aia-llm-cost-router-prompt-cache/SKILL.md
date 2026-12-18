---
name: aia-llm-cost-router-prompt-cache
description: >-
  Kích hoạt khi: Hóa đơn API LLM (OpenAI, Anthropic, Gemini) tăng vọt khi doanh nghiệp mở rộng số lượng người dùng hoặc xử lý hàng chục nghìn văn bản mỗi ngày. Thiết kế kiến trúc tối ưu chi phí và độ trễ khi gọi API LLM quy mô lớn: phân tầng độ khó tác vụ để định tuyến sang mô hình phù hợp (Model Routing), cấu trúc hóa Prompt để tận dụng Prompt Caching, cắt giảm token thừa và áp dụng Batch API. Đầu ra: Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.
---

# Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Repository:** `vbc-official/aia-llm-cost-router-prompt-cache`

## 1. Khi nào kích hoạt
- Hóa đơn API LLM (OpenAI, Anthropic, Gemini) tăng vọt khi doanh nghiệp mở rộng số lượng người dùng hoặc xử lý hàng chục nghìn văn bản mỗi ngày.
- Hệ thống đang dùng mô hình đắt tiền nhất (flagship) cho cả những tác vụ đơn giản như phân loại nhãn, trích xuất ngày tháng hay kiểm tra ngôn ngữ.
- System Prompt và tài liệu ngữ cảnh dài lặp đi lặp lại trong nhiều lượt gọi nhưng chưa được sắp xếp để kích hoạt Prompt Caching.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Nguyên tắc tối ưu FinOps cho AI: đo lường Cost per Successful Task thay vì chỉ nhìn giá mỗi triệu token.
- Tài liệu kỹ thuật về Prompt Caching (Prefix Caching) của các nhà cung cấp mô hình: phần tiền tố tĩnh phải đặt ở đầu prompt và vượt ngưỡng token tối thiểu.
- Kiểm soát ngân sách (Rate Limit & Budget Cap) theo từng phòng ban/ứng dụng để tránh sự cố vòng lặp vô hạn làm cháy tài khoản API.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Nhật ký sử dụng LLM hiện tại** | Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng. |
| **Danh mục tác vụ & Yêu cầu độ trễ** | Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp. |
| **Bộ dữ liệu kiểm chuẩn chất lượng** | 30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng. |
| **Ngân sách mục tiêu & Ngưỡng cảnh báo** | Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Kiểm toán Token và phân loại độ phức tạp tác vụ
  - Đo tỷ lệ Input Token vs Output Token cho từng endpoint; xác định 20% tính năng đang chiếm 80% tổng chi phí.
  - Phân loại tác vụ thành 3 cấp: Tier 1 (phân loại, trích xuất đơn giản), Tier 2 (tóm tắt, RAG chuẩn), Tier 3 (suy luận đa bước, viết code phức tạp).

### Bước 2: Thiết kế bộ định tuyến mô hình (Model Router) và Cascade
  - Định tuyến các tác vụ Tier 1 sang mô hình nhỏ/nhanh (chi phí thấp hơn 10-20 lần) và chỉ dùng mô hình lớn cho Tier 3.
  - Áp dụng cơ chế Cascade cho tác vụ trung bình: thử mô hình nhỏ trước, nếu không đạt kiểm tra schema hoặc độ tin cậy thấp mới fallback sang mô hình lớn.

### Bước 3: Tái cấu trúc Prompt để kích hoạt Prompt Caching
  - Đặt toàn bộ phần tĩnh (System Prompt, quy tắc định dạng, bộ ví dụ few-shot, tài liệu nền chung) lên đầu prompt, đẩy toàn bộ biến động (câu hỏi người dùng, thời gian hiện tại) xuống cuối.
  - Kiểm tra kích thước tiền tố tĩnh đạt ngưỡng tối thiểu của nhà cung cấp (ví dụ >= 1024 hoặc 2048 tokens) và theo dõi tỷ lệ Cache Hit Rate trên log API.

### Bước 4: Chuyển tác vụ không khẩn cấp sang Batch API và Semantic Cache
  - Gom các tác vụ chạy đêm (làm giàu dữ liệu sản phẩm, phân tích cảm xúc hàng loạt, chấm điểm CV theo lô) sang Batch API để giảm 50% đơn giá.
  - Thêm lớp Semantic Cache (Redis/Vector) cho các câu hỏi lặp lại phổ biến (FAQ) để trả lời tức thì với chi phí LLM bằng 0.

### Bước 5: Cài đặt Budget Guardrails và kiểm định chất lượng sau tối ưu
  - Thiết lập giới hạn max_tokens hợp lý, cảnh báo chi phí theo ngày và ngắt mạch (circuit breaker) nếu một user/workflow gọi bất thường.
  - Chạy so sánh A/B trên bộ dữ liệu kiểm chuẩn để xác nhận chất lượng đầu ra sau khi routing/nén prompt đạt >= 95% so với bản gốc.

## 5. Công thức & Quy tắc kiểm soát
- Quy tắc vàng Prompt Caching: [Static System Instructions + Static Few-shot + Static Context] (Đầu) + [Dynamic User Input / Timestamp] (Cuối).
- Công thức tổng chi phí: Total_Cost = (Uncached_In * P_in + Cached_In * P_cache + Out * P_out) * (1 - Batch_Discount).
- Giới hạn bảo vệ Output: Luôn đặt max_tokens sát với nhu cầu thực tế và yêu cầu JSON ngắn gọn (bỏ lời giải thích thừa nếu không cần thiết).

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Chèn ngày giờ hiện tại (timestamp) hoặc ID phiên vào ngay dòng đầu tiên của System Prompt làm vô hiệu hóa hoàn toàn Prompt Caching.
- [!] Hạ cấp toàn bộ sang mô hình nhỏ mà không chạy bộ test kiểm chuẩn khiến tỷ lệ lỗi JSON hoặc trả lời sai tăng vọt.
- [!] Không đặt giới hạn số lần gọi hoặc max_tokens trong vòng lặp agent khiến một bug nhỏ đốt hết ngân sách tháng chỉ trong vài giờ.

### Checklist đầu ra bắt buộc
- [ ] Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.
- [ ] Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình.
- [ ] Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate.
- [ ] Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu.
