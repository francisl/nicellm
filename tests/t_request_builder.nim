import std/[unittest, json, strutils]
import nicellm/types
import nicellm/providers
import nicellm/request_builder

suite "request_builder":
  test "toJsonMessages builds OpenAI-style array":
    let messages = @[
      ChatMessage(role: "system", content: "You are helpful."),
      ChatMessage(role: "user", content: "Hello")
    ]
    let arr = toJsonMessages(messages)
    check arr.kind == JArray
    check arr.len == 2
    check arr[0]["role"].getStr() == "system"
    check arr[1]["content"].getStr() == "Hello"

  test "anthropic buildRequest collects system and uses /messages":
    let messages = @[
      ChatMessage(role: "system", content: "s1"),
      ChatMessage(role: "user", content: "u1"),
      ChatMessage(role: "system", content: "s2"),
      ChatMessage(role: "assistant", content: "a1")
    ]
    let ctx = buildContext("anthropic/claude-3-5-sonnet", 0.2, 128, baseUrl = "https://api.anthropic.com/v1", apiKey = "k")
    let (url, headers, body) = buildRequest(ctx, messages, 0.2, 128)
    discard headers
    check url == "https://api.anthropic.com/v1/messages"
    check body.hasKey("system")
    check body["system"].getStr() == "s1\n\ns2"
    check body["messages"].len == 2

  test "openai bearer header added when Authorization has no prefix":
    let messages = @[ChatMessage(role: "user", content: "hi")]
    let ctx = buildContext("openai/gpt-4o", 1.0, 64, baseUrl = "https://api.openai.com/v1", apiKey = "abc")
    let (url, headers, body) = buildRequest(ctx, messages, 1.0, 64)
    discard url
    discard body
    var auth: string = ""
    for (k, v) in headers:
      if k == "Authorization": auth = v
    check auth == "Bearer abc"