import std/[unittest, json]
import nicellm/parsers

suite "parsers.anthropicToOpenAI":
  test "maps content[0].text to OpenAI message content":
    let anthropicResp = %*{
      "id": "msg_123",
      "role": "assistant",
      "content": [ {"type": "text", "text": "ok"} ],
      "stop_reason": "end_turn"
    }
    let out = anthropicToOpenAI(anthropicResp, "anthropic/claude-3-5-sonnet")
    check out["object"].getStr() == "chat.completion"
    check out["choices"][0]["message"]["content"].getStr() == "ok"

  test "falls back to output_text when content missing":
    let anthropicResp = %*{ "output_text": "hi" }
    let out = anthropicToOpenAI(anthropicResp, "anthropic/claude-3-5-sonnet")
    check out["choices"][0]["message"]["content"].getStr() == "hi"