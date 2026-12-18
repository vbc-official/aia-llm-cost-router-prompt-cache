import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
  "id": "460",
  "slug": "aia-llm-cost-router-prompt-cache",
  "title": "Tối ưu chi phí gọi API LLM bằng định tuyến mô hình và Prompt Caching",
  "description": "Thiết kế kiến trúc tối ưu chi phí và độ trễ khi gọi API LLM quy mô lớn: phân tầng độ khó tác vụ để định tuyến sang mô hình phù hợp (Model Routing), cấu trúc hóa Prompt để tận dụng Prompt Caching, cắt giảm token thừa và áp dụng Batch API.",
  "category": "AI Agent, Tự động hóa & BI Dữ liệu",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Nhật ký sử dụng LLM hiện tại",
      "detail": "Thống kê số request/ngày, số input/output token trung bình, mô hình đang dùng và chi phí theo từng tính năng."
    },
    {
      "field": "Danh mục tác vụ & Yêu cầu độ trễ",
      "detail": "Phân loại tác vụ: Real-time chat (< 2s) vs Xử lý nền (Batch 24h), tác vụ đơn giản vs suy luận phức tạp."
    },
    {
      "field": "Bộ dữ liệu kiểm chuẩn chất lượng",
      "detail": "30-50 mẫu đầu vào/đầu ra chuẩn để đảm bảo việc chuyển sang mô hình nhỏ hơn không làm tụt chất lượng."
    },
    {
      "field": "Ngân sách mục tiêu & Ngưỡng cảnh báo",
      "detail": "Chi phí tối đa cho phép theo ngày/tháng và mức giảm chi phí kỳ vọng."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm toán Token và phân loại độ phức tạp tác vụ",
      "actions": [
        "Đo tỷ lệ Input Token vs Output Token cho từng endpoint; xác định 20% tính năng đang chiếm 80% tổng chi phí.",
        "Phân loại tác vụ thành 3 cấp: Tier 1 (phân loại, trích xuất đơn giản), Tier 2 (tóm tắt, RAG chuẩn), Tier 3 (suy luận đa bước, viết code phức tạp)."
      ]
    },
    {
      "stepTitle": "Thiết kế bộ định tuyến mô hình (Model Router) và Cascade",
      "actions": [
        "Định tuyến các tác vụ Tier 1 sang mô hình nhỏ/nhanh (chi phí thấp hơn 10-20 lần) và chỉ dùng mô hình lớn cho Tier 3.",
        "Áp dụng cơ chế Cascade cho tác vụ trung bình: thử mô hình nhỏ trước, nếu không đạt kiểm tra schema hoặc độ tin cậy thấp mới fallback sang mô hình lớn."
      ]
    },
    {
      "stepTitle": "Tái cấu trúc Prompt để kích hoạt Prompt Caching",
      "actions": [
        "Đặt toàn bộ phần tĩnh (System Prompt, quy tắc định dạng, bộ ví dụ few-shot, tài liệu nền chung) lên đầu prompt, đẩy toàn bộ biến động (câu hỏi người dùng, thời gian hiện tại) xuống cuối.",
        "Kiểm tra kích thước tiền tố tĩnh đạt ngưỡng tối thiểu của nhà cung cấp (ví dụ >= 1024 hoặc 2048 tokens) và theo dõi tỷ lệ Cache Hit Rate trên log API."
      ]
    },
    {
      "stepTitle": "Chuyển tác vụ không khẩn cấp sang Batch API và Semantic Cache",
      "actions": [
        "Gom các tác vụ chạy đêm (làm giàu dữ liệu sản phẩm, phân tích cảm xúc hàng loạt, chấm điểm CV theo lô) sang Batch API để giảm 50% đơn giá.",
        "Thêm lớp Semantic Cache (Redis/Vector) cho các câu hỏi lặp lại phổ biến (FAQ) để trả lời tức thì với chi phí LLM bằng 0."
      ]
    },
    {
      "stepTitle": "Cài đặt Budget Guardrails và kiểm định chất lượng sau tối ưu",
      "actions": [
        "Thiết lập giới hạn max_tokens hợp lý, cảnh báo chi phí theo ngày và ngắt mạch (circuit breaker) nếu một user/workflow gọi bất thường.",
        "Chạy so sánh A/B trên bộ dữ liệu kiểm chuẩn để xác nhận chất lượng đầu ra sau khi routing/nén prompt đạt >= 95% so với bản gốc."
      ]
    }
  ],
  "rules": [
    "Quy tắc vàng Prompt Caching: [Static System Instructions + Static Few-shot + Static Context] (Đầu) + [Dynamic User Input / Timestamp] (Cuối).",
    "Công thức tổng chi phí: Total_Cost = (Uncached_In * P_in + Cached_In * P_cache + Out * P_out) * (1 - Batch_Discount).",
    "Giới hạn bảo vệ Output: Luôn đặt max_tokens sát với nhu cầu thực tế và yêu cầu JSON ngắn gọn (bỏ lời giải thích thừa nếu không cần thiết)."
  ],
  "pitfalls": [
    "Chèn ngày giờ hiện tại (timestamp) hoặc ID phiên vào ngay dòng đầu tiên của System Prompt làm vô hiệu hóa hoàn toàn Prompt Caching.",
    "Hạ cấp toàn bộ sang mô hình nhỏ mà không chạy bộ test kiểm chuẩn khiến tỷ lệ lỗi JSON hoặc trả lời sai tăng vọt.",
    "Không đặt giới hạn số lần gọi hoặc max_tokens trong vòng lặp agent khiến một bug nhỏ đốt hết ngân sách tháng chỉ trong vài giờ."
  ],
  "checklist": [
    "Bảng kiểm toán chi phí Token hiện tại theo từng tính năng và phân tầng Tier 1/2/3.",
    "Kiến trúc Model Router & Fallback Cascade kèm cấu hình ngưỡng chuyển mô hình.",
    "Template Prompt đã tái cấu trúc chuẩn Prefix Caching và báo cáo Cache Hit Rate.",
    "Hệ thống giới hạn ngân sách (Quota/Rate Limit) và kết quả so sánh chất lượng trước/sau tối ưu."
  ]
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
