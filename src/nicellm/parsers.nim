import std/[json, times]

# Provider-specific response normalization

## Normalize an Anthropic messages response to the OpenAI chat.completion shape.
## Extracts text content and maps common metadata fields.
proc anthropicToOpenAI*(resp: JsonNode, model: string): JsonNode =
  let text = block:
    if resp.hasKey("content") and resp["content"].kind == JArray and resp["content"].len > 0:
      let first = resp["content"][0]
      if first.hasKey("text"): first["text"].getStr()
      else: $first
    else:
      if resp.hasKey("output_text"): resp["output_text"].getStr() else: ""
  %*{
    "id": (if resp.hasKey("id"): resp["id"] else: newJString("")),
    "object": "chat.completion",
    "created": (getTime().toUnix()).int,
    "model": model,
    "choices": [ %*{
      "index": 0,
      "message": {"role": (if resp.hasKey("role"): resp["role"].getStr() else: "assistant"), "content": text},
      "finish_reason": (if resp.hasKey("stop_reason"): resp["stop_reason"].getStr() else: "stop")
    } ]
  }
