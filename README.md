# Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching

> **Nhóm chuyên môn:** AI Agent, Tự động hóa & BI Dữ liệu | **Kho độc lập:** `vbc-official/aia-llm-cost-router-prompt-cache` | **Giấy phép:** MIT

Thiết kế kiến trúc tối ưu chi phí và độ trễ khi gọi API LLM quy mô lớn: phân tầng độ khó tác vụ để định tuyến sang mô hình phù hợp (Model Routing), cấu trúc hóa Prompt để tận dụng Prompt Caching, cắt giảm token thừa và áp dụng Batch API.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Hóa đơn API LLM (OpenAI, Anthropic, Gemini) tăng vọt khi doanh nghiệp mở rộng số lượng người dùng hoặc xử lý hàng chục nghìn văn bản mỗi ngày.
- Hệ thống đang dùng mô hình đắt tiền nhất (flagship) cho cả những tác vụ đơn giản như phân loại nhãn, trích xuất ngày tháng hay kiểm tra ngôn ngữ.
- System Prompt và tài liệu ngữ cảnh dài lặp đi lặp lại trong nhiều lượt gọi nhưng chưa được sắp xếp để kích hoạt Prompt Caching.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `aia-llm-cost-router-prompt-cache` để thực hiện: Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Nguyên tắc tối ưu FinOps cho AI: đo lường Cost per Successful Task thay vì chỉ nhìn giá mỗi triệu token.
- Tài liệu kỹ thuật về Prompt Caching (Prefix Caching) của các nhà cung cấp mô hình: phần tiền tố tĩnh phải đặt ở đầu prompt và vượt ngưỡng token tối thiểu.
- Kiểm soát ngân sách (Rate Limit & Budget Cap) theo từng phòng ban/ứng dụng để tránh sự cố vòng lặp vô hạn làm cháy tài khoản API.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Nhật ký sử dụng LLM hiện tại** | Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng. |
| **Danh mục tác vụ & Yêu cầu độ trễ** | Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp. |
| **Bộ dữ liệu kiểm chuẩn chất lượng** | 30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng. |
| **Ngân sách mục tiêu & Ngưỡng cảnh báo** | Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Nhật ký sử dụng LLM hiện tại": "<Thống kê số request/ngày, số input/output token >",
  "Danh mục tác vụ & Yêu cầu độ trễ": "<Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý>",
  "Bộ dữ liệu kiểm chuẩn chất lượng": "<30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc c>",
  "Ngân sách mục tiêu & Ngưỡng cảnh báo": "<Chi phí tối đa cho phép theo ngày/tháng và mức g>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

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

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Quy tắc vàng Prompt Caching: [Static System Instructions + Static Few-shot + Static Context] (Đầu) + [Dynamic User Input / Timestamp] (Cuối).
- Công thức tổng chi phí: Total_Cost = (Uncached_In * P_in + Cached_In * P_cache + Out * P_out) * (1 - Batch_Discount).
- Giới hạn bảo vệ Output: Luôn đặt max_tokens sát với nhu cầu thực tế và yêu cầu JSON ngắn gọn (bỏ lời giải thích thừa nếu không cần thiết).

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Chèn ngày giờ hiện tại (timestamp) hoặc ID phiên vào ngay dòng đầu tiên của System Prompt làm vô hiệu hóa hoàn toàn Prompt Caching.
- [!] Hạ cấp toàn bộ sang mô hình nhỏ mà không chạy bộ test kiểm chuẩn khiến tỷ lệ lỗi JSON hoặc trả lời sai tăng vọt.
- [!] Không đặt giới hạn số lần gọi hoặc max_tokens trong vòng lặp agent khiến một bug nhỏ đốt hết ngân sách tháng chỉ trong vài giờ.

### Checklist đầu ra bắt buộc
- [ ] Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.
- [ ] Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình.
- [ ] Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate.
- [ ] Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/aia-llm-cost-router-prompt-cache.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\aia-llm-cost-router-prompt-cache` (Windows) hoặc `~/.gemini/config/plugins/aia-llm-cost-router-prompt-cache` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/aia-llm-cost-router-prompt-cache/` vào `.agents/skills/aia-llm-cost-router-prompt-cache` hoặc `.claude/skills/aia-llm-cost-router-prompt-cache`.

### Cấu trúc tệp trong Repository
```text
aia-llm-cost-router-prompt-cache/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/aia-llm-cost-router-prompt-cache/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
