# `.cursor` — Workspace cho AI Agent

> **Ngôn ngữ / Language:** [Tiếng Việt](README.vi.md) · [English](README.md)

Một bộ operating system có thể tái sử dụng cho AI coding agent.

Nguyên tắc thiết kế:

```text
Chỉ đọc thứ cần thiết
→ xác định điều gì phải luôn đúng
→ thực hiện thay đổi nhỏ và an toàn nhất
→ kiểm tra đúng độ sâu
→ báo cáo evidence và residual risk
```

Repository này được thiết kế như thư viện dùng chung. Rule riêng của từng ứng dụng nên nằm trong repository của ứng dụng đó.

## Bắt đầu từ đây

| Mục đích | Nơi sở hữu |
|---|---|
| Risk, scope, routing, approval, context, verification | [`AGENTS.md`](AGENTS.md) |
| Frontend | [`prompts/frontend.md`](prompts/frontend.md) |
| Backend Java / Spring / GraphQL | [`prompts/backend.md`](prompts/backend.md) |
| Backend Node / Express / Prisma | [`prompts/backend-node.md`](prompts/backend-node.md) |
| Security baseline dùng chung | [`prompts/security-baseline.md`](prompts/security-baseline.md) |
| Khởi tạo project | [`prompts/project-init.md`](prompts/project-init.md) |
| Khởi tạo FE | [`prompts/project-init-fe.md`](prompts/project-init-fe.md) |
| Khởi tạo BE | [`prompts/project-init-be.md`](prompts/project-init-be.md) |
| Khởi tạo FE/BE tách riêng | [`prompts/project-init-split.md`](prompts/project-init-split.md) |
| Contract FE↔BE | [`prompts/project-init-contract.md`](prompts/project-init-contract.md) |
| Evidence và failure analysis trước khi code | [`prompts/reference-crosscheck.md`](prompts/reference-crosscheck.md) |
| Truy vết requirement dùng chung | [`prompts/requirement-traceability.md`](prompts/requirement-traceability.md) |
| Review độ đầy đủ của plan trước khi trình duyệt | [`agents/plan-completeness-reviewer.md`](agents/plan-completeness-reviewer.md) |
| Công việc nhiều repository / dependency theo giai đoạn | [`prompts/cross-repo-changes.md`](prompts/cross-repo-changes.md) |
| Review staged / branch / working tree | [`prompts/staged-review.md`](prompts/staged-review.md) |
| Audit và biên soạn prompt/rule/workflow | [`prompts/prompt-engineer.md`](prompts/prompt-engineer.md) |
| Vòng đời thực thi plan đã duyệt | [`prompts/autonomous-execution.md`](prompts/autonomous-execution.md) |
| Lập UI plan từ screenshot/Figma | [`prompts/ui-design-plan.md`](prompts/ui-design-plan.md) |
| Triển khai UI từ design | [`prompts/ui-design-to-code.md`](prompts/ui-design-to-code.md) |
| Review baseline | [`prompts/review-output-baseline.md`](prompts/review-output-baseline.md) |
| Logic state, command, effect và lifecycle bất đồng bộ dùng chung | [`prompts/state-control-flow.md`](prompts/state-control-flow.md) |
| Testing | [`prompts/testing.md`](prompts/testing.md) |
| Công việc nhiều giai đoạn / context lớn | [`prompts/context-management.md`](prompts/context-management.md) |
| Refactor | [`prompts/refactor.md`](prompts/refactor.md) |
| Skill router | [`prompts/skill-routing.md`](prompts/skill-routing.md) |
| Frontend skill router | [`prompts/frontend-vercel-skills.md`](prompts/frontend-vercel-skills.md) |
| Skill inventory | [`docs/skill-inventory.md`](docs/skill-inventory.md) |
| Phiên bản upstream đã khóa | [`docs/skill-upstream-lock.json`](docs/skill-upstream-lock.json) |
| Security provenance | [`docs/security-skill-provenance.md`](docs/security-skill-provenance.md) |
| Workspace validator | [`scripts/prompt/validate-workspace.ps1`](scripts/prompt/validate-workspace.ps1) |

## Kiến trúc

```text
AGENTS.md
   ↓
primary domain prompt
   ↓
canonical policy / contract
   ↓
conditional specialized skill
   ↓
validator / tests / runtime evidence
```

Mỗi rule có một nơi sở hữu. Các file khác chỉ reference owner thay vì copy lại policy. `AGENTS.md` giữ vai trò kernel điều phối scope, risk, approval, routing và safety; quy tắc quản lý context chi tiết được chuyển sang `context-management.md` và chỉ load khi đúng trigger.

## Quy trình thực thi plan đã duyệt

Với task Standard/High hoặc task có yêu cầu lập plan, plan đã duyệt là ranh giới thực thi:

yêu cầu người dùng + Jira/spec/design/contract + quyết định liên quan
→ kiểm kê nguồn và revision
→ requirement nguyên tử cùng disposition rõ ràng
→ đối chiếu hai chiều requirement ↔ TODO ↔ verification
→ reviewer độc lập, chỉ đọc, kiểm tra độ đầy đủ của plan
→ người dùng chốt plan một lần
→ tự động code
→ review spec/phạm vi + review độc lập lỗi/regression
→ chỉ sửa finding có bằng chứng và thuộc phạm vi
→ tự động test + E2E Chrome DevTools MCP cho thay đổi runtime FE
→ rà soát diff/phạm vi lần cuối
→ chỉ báo COMPLETED khi toàn bộ kiểm tra bắt buộc PASS

Vòng review/fix/test giới hạn tối đa **3 chu kỳ cho mỗi plan** và dừng sớm khi không có bằng chứng hoặc tiến triển mới. Nếu còn lỗi chưa xử lý hoặc môi trường bắt buộc không khả dụng, báo NEEDS_DECISION / BLOCKED, không báo hoàn thành. Finding ngoài phạm vi được ghi riêng để xử lý ở task khác.

Trước khi tạo plan, agent phải tìm plan hiện có theo task ID và phạm vi. Nếu đã có plan trùng task/phạm vi thì dùng lại chính file đó, không tạo bản sao. Với plan đã duyệt/đang thực hiện, agent tiếp tục từ TODO chưa hoàn tất đầu tiên theo dependency, giữ nguyên các mục đã xong. Nếu thiếu checklist chuẩn, agent bổ sung ngay trong file plan hiện tại và không thay thế TODO riêng của task. Trạng thái chờ duyệt và BLOCKED vẫn phải tuân thủ; không tạo plan mới để né các gate này.

Mỗi plan có checklist TODO cố định (T01–T12), bảng theo dõi 3 chu kỳ và mục Verification Evidence. Agent đánh dấu từng việc ngay khi hoàn tất bằng `scripts/plan-state.mjs`; người dùng có thể theo dõi trực tiếp trong file plan. Sau khi duyệt plan, agent kích hoạt state và Cursor Stop Hook tự nhắc tiếp tục khi còn TODO. Hook chỉ chạy khi có plan active và giới hạn tối đa 5 lượt follow-up; hết giới hạn sẽ chuyển BLOCKED. Có thể tiếp tục plan BLOCKED bằng lệnh `resume --reason`; TODO và lịch sử chu kỳ được giữ nguyên.

Mọi plan được kiểm tra trước khi trình duyệt bởi `plan-completeness-reviewer` trong context riêng, chỉ đọc. Sau khi code, hai reviewer read-only tiếp tục kiểm tra spec/phạm vi và lỗi/regression: `spec-scope-reviewer` và `defect-regression-reviewer`. Không được tự nhận review độc lập nếu runtime không cung cấp reviewer riêng.

### Ownership

- `AGENTS.md` — risk, scope, approval, routing, context, Git/data safety, verification toàn cục.
- `prompts/` — orchestration theo task và stack, gồm hướng dẫn context-management được load có điều kiện.
- `agents/plan-completeness-reviewer.md` — audit độc lập trước khi trình duyệt: độ phủ nguồn, disposition requirement, truy vết TODO và phân loại scope.
- `security-baseline.md` — security policy và security invariants dùng chung.
- `contracts/` — expected behavior dạng máy đọc được.
- `skills/` — capability chuyên biệt; nội dung upstream được coi là external dependency, còn curated security skills giữ provenance riêng.
- `scripts/` — validation có thể thực thi.
- `docs/` — inventory, provenance, examples và maintenance notes.

## Security workflow

Security dùng progressive disclosure, không phải một checklist khổng lồ luôn được load:

```text
Security-sensitive task
        ↓
security-baseline.md
        ↓
specialized skill khi đúng trigger
        ↓
security verification
```

Baseline bao phủ authentication, authorization, resource/tenant isolation, input/application security, browser security, secrets, service boundaries, observability và dependency risk.

Các curated specialized skills gồm:

- Trail of Bits sharp-edges
- Trail of Bits variant-analysis
- DevSecOps security scanning
- Malicious npm package triage
- OPA/Gatekeeper policy-as-code

Các skill này là conditional và không được load chỉ vì chúng tồn tại.

## FE / BE initialization

`project-init-fe.md` và `project-init-be.md` được giữ mỏng có chủ đích. Chúng chỉ xử lý setup riêng của stack và delegate security/contract policy cho canonical owner.

Với ứng dụng tách FE/BE:

```text
project-init-split
   ├── project-init-fe
   ├── project-init-be
   └── project-init-contract (chỉ khi đang định nghĩa API semantics cụ thể)
```

Split orchestrator là một workflow family nên không bị prompt-cap thông thường hiểu nhầm là các workflow độc lập.

## Contracts và validators

Repository có contract cho:

- UI design
- FE↔BE boundary
- backend state transitions

Schema dùng core fields rõ ràng và một `metadata` extension point có chủ đích, thay vì chấp nhận tùy ý mọi field lạ.

Chạy workspace validator:

```powershell
powershell -ExecutionPolicy Bypass -File .cursor/scripts/prompt/validate-workspace.ps1
```

CI cũng chạy validator này và parse toàn bộ JSON contract ở mỗi push và pull request.

## MCP configuration

Repository này **không chứa database credential hoặc MCP configuration riêng của workspace**.

Dùng [`mcp.example.json`](mcp.example.json) làm baseline portable và cấu hình MCP riêng trong Cursor environment của bạn.

Không commit production database URI, internal project path hoặc credential có quyền read/write vào repository general-purpose này.

## Script vận hành

Script dọn cache Cursor trên Windows mặc định chỉ hiển thị kế hoạch, không xóa dữ liệu:

```powershell
# Chỉ xem trước, không thay đổi dữ liệu
.\cleanup-cursor.ps1

# Xem trước thao tác xóa cache
.\cleanup-cursor.ps1 -Apply -WhatIf

# Chỉ xóa các thư mục cache
.\cleanup-cursor.ps1 -Apply

# Xóa lịch sử Agent/chat sau khi tạo và xác minh backup database
.\cleanup-cursor.ps1 -Apply -CleanAgentHistory -Confirm

# Chỉ xóa state.vscdb.backup cũ khi yêu cầu rõ ràng
.\cleanup-cursor.ps1 -Apply -RemoveLegacyDatabaseBackup -Confirm
```

Script không tự ép đóng Cursor. Hãy đóng Cursor thủ công trước khi chạy thao tác xóa. Lịch sử Agent/chat và backup database cũ được giữ mặc định, chỉ xóa khi truyền switch tương ứng. Script hỗ trợ -WhatIf và -Confirm; nếu SQLite hoặc bước xác minh backup thất bại, script dừng và không báo thành công.

## Skill inventory

Xem [`docs/skill-inventory.md`](docs/skill-inventory.md) để biết trạng thái và mức độ đầy đủ của từng skill. [`docs/skill-upstream-lock.json`](docs/skill-upstream-lock.json) ghi lại repository, commit nguồn, đường dẫn và trạng thái đồng bộ của từng skill. Các bản workspace-adapted giữ nguyên quy tắc an toàn nội bộ, không bị ghi đè mù quáng bởi upstream.

Một skill không được route mặc định không có nghĩa nó bị lỗi hoặc vô dụng.

## Maintenance

Sau khi thay đổi prompt, rule, contract, routing hoặc skill provenance:

```text
1. Kiểm tra canonical ownership
2. Kiểm tra prompt/skill references
3. Kiểm tra contract schemas
4. Chạy validate-workspace.ps1
5. Để CI enforce cùng các kiểm tra đó
```

Khi một bug mới làm lộ ra failure pattern có thể tái sử dụng, cập nhật canonical rule owner hoặc verification method. Không biến general prompt thành catalog của từng bug cụ thể.

## Phiên bản ngôn ngữ

- Tiếng Việt: [`README.vi.md`](README.vi.md)
- English: [`README.md`](README.md)

Khi kiến trúc thay đổi, hai README phải được cập nhật đồng bộ về mặt ý nghĩa.
