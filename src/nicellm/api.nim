import std/json
import ./types
import ./providers
import ./request_builder
import ./http_utils
import ./parsers

## Perform a provider-agnostic chat completion and return OpenAI-shaped JSON.
## Routes by model prefix, builds and sends the request, and normalizes Anthropic.
proc completion*(model: string,
                 messages: seq[ChatMessage],
                 temperature: float64 = 1.0,
                 maxTokens: int = 1024,
                 baseUrl: string = "",
                 apiKey: string = ""): JsonNode =
  ## High-level chat completion that routes to provider based on model prefix.
  ## Model examples:
  ## - "openai/gpt-4o"
  ## - "openrouter/openai/gpt-4o"
  ## - "anthropic/claude-3-5-sonnet-20241022"
  ## - "localhost/lmstudio" (LM Studio default endpoint)
  ## - "http://localhost:1234/v1/chat/completions" (OpenAI-compatible URL)

  let ctx = buildContext(model, temperature, maxTokens, baseUrl, apiKey)
  let (url, headers, body) = buildRequest(ctx, messages, temperature, maxTokens)

  lastRequest = (url: url, headers: headers, body: body)

  let (_, rawResp) = httpPost(url, headers, body)

  case ctx.provider
  of pkAnthropic:
    return anthropicToOpenAI(rawResp, ctx.modelValue)
  else:
    # Assume OpenAI-compatible response
    return rawResp
