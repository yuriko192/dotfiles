// aim hook omp: reports this session to aim. Added by `aim hooks install omp`.
export default function (pi) {
  const exe = "/Users/ivan.wijaya/.local/bin/aim";
  const run = (ctx, id, event, ...args) =>
    Promise.resolve()
      .then(() => pi.exec(exe, ["hook", "omp", event, id, ctx.cwd, ctx.sessionManager.getSessionFile() ?? "", ...args], { cwd: ctx.cwd, timeout: 5000 }))
      .catch(() => ({ code: -1, stdout: "" }));
  const id = ctx => ctx.sessionManager.getSessionId();
  const tracked = ctx => ctx.agent.kind === "main" && ctx.mode !== "print" && ctx.mode !== "json";
  let current = "";
  pi.on("session_start", async (_e, ctx) => {
    if (!tracked(ctx)) return;
    current = id(ctx);
    await run(ctx, current, "session_start");
  });
  for (const name of ["session_switch", "session_branch"]) pi.on(name, async (_e, ctx) => {
    if (!tracked(ctx)) return;
    const next = id(ctx);
    if (current && current !== next) await run(ctx, current, "session_end");
    current = next;
    await run(ctx, next, "session_start");
  });
  pi.on("before_agent_start", async (e, ctx) => {
    if (!tracked(ctx) || e.reason !== "prompt") return;
    const r = await run(ctx, current || id(ctx), "before_agent_start", String(e.prompt ?? "").slice(0, 2000));
    const text = r.stdout.trim();
    return text ? { message: { customType: "aim-reminder", content: text, display: false } } : undefined;
  });
  pi.on("agent_start", async (_e, ctx) => {
    if (tracked(ctx)) await run(ctx, current || id(ctx), "agent_start");
  });
  pi.on("agent_end", async (e, ctx) => {
    if (tracked(ctx)) await run(ctx, current || id(ctx), "agent_end", e.willContinue || e.awaitingAsyncWork ? "1" : "0");
  });
  pi.on("tool_approval_requested", async (_e, ctx) => {
    if (tracked(ctx)) await run(ctx, current || id(ctx), "needs_input");
  });
  pi.on("tool_approval_resolved", async (_e, ctx) => {
    if (tracked(ctx)) await run(ctx, current || id(ctx), "working");
  });
  pi.on("tool_call", async (e, ctx) => {
    if (e.toolName !== "bash") return;
    const r = await run(ctx, current || id(ctx), "tool_call", ctx.agent.kind === "sub" ? "1" : "0", String(e.input.command ?? ""));
    if (r.code !== 0) return;
    try {
      const out = JSON.parse(r.stdout.trim());
      if (out.block) return { block: true, reason: out.reason };
      if (out.command) return { input: { ...e.input, command: out.command } };
    } catch {}
  });
  pi.on("session_shutdown", async (e, ctx) => {
    if (e.reason === "reload" || !tracked(ctx)) return;
    await run(ctx, current || id(ctx), "session_end");
  });
}
