import std/[unittest, json, strutils]
import nicellm

proc fakeHttpEcho(url: string, headers: seq[(string,string)], body: JsonNode): (int, JsonNode) =
  let model = if body.hasKey("model"): body["model"].getStr() else: "unknown"
  let text = if body.hasKey("messages") and body["messages"].len > 0: body["messages"][^1]["content"].getStr() else: ""
  let resp = %*{
    "id": "cmpl-123",
    "object": "chat.completion",
    "created": 0,
    "model": model,
    "choices": [ %*{
      "index": 0,
      "message": {"role": "assistant", "content": "echo: " & text},
      "finish_reason": "stop"
    } ]
  }
  (200, resp)

proc fakeAnthropic(url: string, headers: seq[(string,string)], body: JsonNode): (int, JsonNode) =
  let anthropicResp = %*{
    "id": "msg_123",
    "role": "assistant",
    "content": [ {"type": "text", "text": "ok"} ],
    "stop_reason": "end_turn"
  }
  (200, anthropicResp)

suite "api.completion routing and responses":
  var savedHttp: HttpPostFn

  setup:
    savedHttp = httpPost
    httpPost = fakeHttpEcho

  teardown:
    httpPost = savedHttp

  test "openai prefix routes to /v1/chat/completions with bearer":
    let messages = @[ChatMessage(role: "user", content: "hi")]
    let resp = completion("openai/gpt-4o", messages)
    let suffix = "/chat/completions"
    check lastRequest.url.len >= suffix.len
    check lastRequest.url.substr(lastRequest.url.len - suffix.len) == suffix
    check resp["choices"][0]["message"]["content"].getStr().startsWith("echo: ")

  test "openrouter uses provided model name and headers":
    let messages = @[ChatMessage(role: "user", content: "hi")]
    discard completion("openrouter/anthropic/claude-3-5-sonnet", messages)
    check lastRequest.url.contains("openrouter.ai")
    var hasReferer = false
    var hasXTitle = false
    for (k, v) in lastRequest.headers:
      if k == "HTTP-Referer": hasReferer = true
      if k == "X-Title": hasXTitle = true
    check hasReferer
    check hasXTitle

  test "anthropic normalizes to openai shape":
    httpPost = fakeAnthropic
    let messages = @[ChatMessage(role: "user", content: "hello")]
    let resp = completion("anthropic/claude-3-5-sonnet", messages)
    check resp["object"].getStr() == "chat.completion"
    check resp["choices"][0]["message"]["content"].getStr() == "ok"

  test "localhost maps to OpenAI-compatible base url":
    let messages = @[ChatMessage(role: "user", content: "ping")]
    discard completion("localhost/lmstudio", messages)
    check lastRequest.url.contains("localhost")

  test "full URL uses given endpoint":
    let messages = @[ChatMessage(role: "user", content: "ping")]
    discard completion("http://localhost:11434/v1/chat/completions", messages)
    check lastRequest.url == "http://localhost:11434/v1/chat/completions"