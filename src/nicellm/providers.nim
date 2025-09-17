import std/[strutils, os, uri]

# Provider detection and context building

type
  ProviderKind* = enum
    pkOpenAI, pkOpenRouter, pkAnthropic, pkUrl, pkLocalhost

  RequestContext* = object
    provider*: ProviderKind
    baseUrl*: string
    path*: string
    modelValue*: string
    apiKeyHeader*: string
    apiKeyValue*: string
    extraHeaders*: seq[(string, string)]

## Parse model string to determine provider and model/URL value.
## Returns (ProviderKind, modelOrUrl).
proc detectProvider*(model: string): (ProviderKind, string) =
  if model.startsWith("http://") or model.startsWith("https://"):
    return (pkUrl, model)
  if model.contains('/'):
    let parts = model.split('/', maxsplit=1)
    let provider = parts[0].toLowerAscii()
    let rest = parts[1]
    case provider
    of "openai": return (pkOpenAI, rest)
    of "openrouter": return (pkOpenRouter, rest)
    of "anthropic": return (pkAnthropic, rest)
    of "localhost": return (pkLocalhost, rest)
    else: return (pkOpenRouter, model) # route unknown prefix through OpenRouter compat
  # Default to OpenAI if no prefix provided
  (pkOpenAI, model)

## Build a `RequestContext` from model, baseUrl, and apiKey (plus environment).
## Populates baseUrl, path, modelValue, auth header/value, and extra headers per provider.
proc buildContext*(model: string, temperature: float64, maxTokens: int, baseUrl = "", apiKey = ""): RequestContext =
  let (provider, value) = detectProvider(model)
  var ctx: RequestContext
  ctx.provider = provider

  case provider
  of pkOpenAI:
    ctx.baseUrl = if baseUrl.len > 0: baseUrl else: getEnv("OPENAI_BASE_URL", "https://api.openai.com/v1")
    ctx.path = "/chat/completions"
    ctx.modelValue = value
    ctx.apiKeyHeader = "Authorization"
    ctx.apiKeyValue = (if apiKey.len > 0: apiKey else: getEnv("OPENAI_API_KEY"))
  of pkOpenRouter:
    ctx.baseUrl = if baseUrl.len > 0: baseUrl else: "https://openrouter.ai/api/v1"
    ctx.path = "/chat/completions"
    # For OpenRouter the model is fully-qualified like "openai/gpt-4o" or "anthropic/claude-3.5-sonnet"
    ctx.modelValue = value
    ctx.apiKeyHeader = "Authorization"
    ctx.apiKeyValue = (if apiKey.len > 0: apiKey else: getEnv("OPENROUTER_API_KEY"))
    ctx.extraHeaders.add(("HTTP-Referer", getEnv("OPENROUTER_HTTP_REFERER", "https://localhost")))
    ctx.extraHeaders.add(("X-Title", getEnv("OPENROUTER_X_TITLE", "nicellm")))
  of pkAnthropic:
    ctx.baseUrl = if baseUrl.len > 0: baseUrl else: "https://api.anthropic.com/v1"
    ctx.path = "/messages"
    ctx.modelValue = value
    ctx.apiKeyHeader = "x-api-key"
    ctx.apiKeyValue = (if apiKey.len > 0: apiKey else: getEnv("ANTHROPIC_API_KEY"))
    ctx.extraHeaders.add(("anthropic-version", getEnv("ANTHROPIC_VERSION", "2023-06-01")))
  of pkLocalhost:
    # Default to LM Studio's OpenAI-compatible server
    let localBase = if baseUrl.len > 0: baseUrl else: getEnv("LMSTUDIO_BASE_URL", getEnv("LOCAL_LLM_URL", "http://localhost:1234/v1"))
    ctx.baseUrl = localBase
    ctx.path = "/chat/completions"
    ctx.modelValue = value
    ctx.apiKeyHeader = "Authorization"
    ctx.apiKeyValue = (if apiKey.len > 0: apiKey else: getEnv("LOCAL_LLM_API_KEY"))
  of pkUrl:
    # If a full URL is provided, use it directly unless it seems to be a base URL (ends with /v1)
    try:
      let u = parseUri(value)
      if u.path.len == 0 or u.path.endsWith("/v1"):
        ctx.baseUrl = value
        ctx.path = "/chat/completions"
      else:
        ctx.baseUrl = value
        ctx.path = "" # includes full path already
    except CatchableError:
      ctx.baseUrl = value
      ctx.path = ""
    ctx.modelValue = "auto"
    ctx.apiKeyHeader = "Authorization"
    ctx.apiKeyValue = (if apiKey.len > 0: apiKey else: getEnv("NICELLM_API_KEY", getEnv("API_KEY")))

  return ctx
