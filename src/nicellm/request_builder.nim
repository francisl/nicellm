import std/[json, strutils]
import ./types
import ./providers

# Capture the last built request for debugging/testing
var lastRequest*: tuple[url: string, headers: seq[(string,string)], body: JsonNode]

## Convert a sequence of `ChatMessage` to an OpenAI-style 'messages' JSON array.
## Used by providers that follow the OpenAI Chat Completions API.
proc toJsonMessages(messages: seq[ChatMessage]): JsonNode =
  result = newJArray()
  for m in messages:
    result.add(%*{"role": m.role, "content": m.content})

## Build provider-specific URL, headers, and JSON body for a completion.
## Handles Authorization/x-api-key, baseUrl+path, and Anthropic 'system' fields.
proc buildRequest*(ctx: RequestContext, messages: seq[ChatMessage], temperature: float64, maxTokens: int): tuple[url: string, headers: seq[(string,string)], body: JsonNode] =
  var headers: seq[(string,string)] = @[]
  if ctx.apiKeyValue.len > 0:
    if ctx.apiKeyHeader.toLowerAscii() == "authorization" and not ctx.apiKeyValue.startsWith("Bearer "):
      headers.add((ctx.apiKeyHeader, "Bearer " & ctx.apiKeyValue))
    else:
      headers.add((ctx.apiKeyHeader, ctx.apiKeyValue))
  for h in ctx.extraHeaders:
    headers.add(h)

  var urlPath = ctx.baseUrl
  if ctx.path.len > 0:
    urlPath = ctx.baseUrl.strip(leading=false, trailing=true, chars={'/'}) & ctx.path

  case ctx.provider
  of pkAnthropic:
    var systemText = newSeq[string]()
    var chatMsgs = newSeq[JsonNode]()
    for m in messages:
      if m.role.toLowerAscii() == "system":
        systemText.add(m.content)
      else:
        chatMsgs.add(%*{"role": m.role, "content": m.content})
    let body = %*{
      "model": ctx.modelValue,
      "messages": chatMsgs,
      "max_tokens": maxTokens,
      "temperature": temperature,
      "system": systemText.join("\n\n").strip()
    }
    (urlPath, headers, body)
  else:
    let body = %*{
      "model": ctx.modelValue,
      "messages": toJsonMessages(messages),
      "temperature": temperature,
      "max_tokens": maxTokens
    }
    (urlPath, headers, body)
