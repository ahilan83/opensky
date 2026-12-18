const test = require("node:test");
const assert = require("node:assert/strict");
const http = require("node:http");
const { promisify } = require("node:util");
const run = promisify(require("node:child_process").execFile);

test(
  "Windows voice agent sends bounded local requests without audio",
  { skip: process.platform !== "win32" },
  async (t) => {
    const calls = [];
    const server = http.createServer(async (req, res) => {
      let data = "";
      for await (const chunk of req) data += chunk;
      calls.push([req.url, JSON.parse(data)]);
      res.setHeader("Content-Type", "application/json");
      res.end(
        JSON.stringify({
          choices: [{ message: { content: "Mock answer" } }],
          message: { content: "Mock answer" },
        }),
      );
    });
    await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
    t.after(() => server.close());
    for (const args of [[], ["-Ollama"]]) {
      const { stdout } = await run("powershell.exe", [
        "-NoProfile",
        "-ExecutionPolicy",
        "RemoteSigned",
        "-File",
        require.resolve("../scripts/voice-agent.ps1"),
        "-Port",
        String(server.address().port),
        "-Prompt",
        "Hello",
        ...args,
      ]);
      assert.match(stdout, /Mock answer/);
    }
    const [[path, body], [other, ollama]] = calls;
    assert.equal(path, "/v1/chat/completions");
    assert.equal(body.max_tokens, 128);
    assert.equal(body.messages[1].content, "Hello");
    assert.equal(body.chat_template_kwargs.enable_thinking, false);
    assert.equal(other, "/api/chat");
    assert.equal(ollama.options.num_ctx, 4096);
  },
);
