import std/[unittest]
import nicellm/providers

suite "providers.detectProvider":
  test "detects known prefixes and urls":
    var kind: ProviderKind
    var value: string

    (kind, value) = detectProvider("openai/gpt-4o")
    check kind == pkOpenAI
    check value == "gpt-4o"

    (kind, value) = detectProvider("openrouter/anthropic/claude")
    check kind == pkOpenRouter
    check value == "anthropic/claude"

    (kind, value) = detectProvider("anthropic/claude-3-5-sonnet")
    check kind == pkAnthropic

    (kind, value) = detectProvider("localhost/lmstudio")
    check kind == pkLocalhost

    (kind, value) = detectProvider("http://localhost:11434/v1/chat/completions")
    check kind == pkUrl
    check value == "http://localhost:11434/v1/chat/completions"

suite "providers.buildContext":
  test "openai context uses provided base and path":
    let ctx = buildContext("openai/gpt-4o", 1.0, 128, baseUrl = "https://api.openai.com/v1", apiKey = "k")
    check ctx.provider == pkOpenAI
    check ctx.baseUrl == "https://api.openai.com/v1"
    check ctx.path == "/chat/completions"
    check ctx.modelValue == "gpt-4o"
    check ctx.apiKeyHeader == "Authorization"

  test "openrouter context uses provided base and adds headers":
    let ctx = buildContext("openrouter/openai/gpt-4o", 1.0, 128, baseUrl = "https://openrouter.ai/api/v1", apiKey = "k")
    check ctx.provider == pkOpenRouter
    check ctx.baseUrl == "https://openrouter.ai/api/v1"
    check ctx.path == "/chat/completions"
    var hasReferer = false
    var hasXTitle = false
    for (k, v) in ctx.extraHeaders:
      if k == "HTTP-Referer": hasReferer = true
      if k == "X-Title": hasXTitle = true
    check hasReferer
    check hasXTitle

  test "anthropic context uses /messages and x-api-key":
    let ctx = buildContext("anthropic/claude", 1.0, 128, baseUrl = "https://api.anthropic.com/v1", apiKey = "k")
    check ctx.provider == pkAnthropic
    check ctx.path == "/messages"
    check ctx.apiKeyHeader == "x-api-key"

  test "localhost context maps to OpenAI-compatible path":
    let ctx = buildContext("localhost/lmstudio", 1.0, 128, baseUrl = "http://localhost:1234/v1", apiKey = "k")
    check ctx.provider == pkLocalhost
    check ctx.baseUrl == "http://localhost:1234/v1"
    check ctx.path == "/chat/completions"

  test "url context uses value directly and model auto":
    let ctx = buildContext("http://localhost:11434/v1/chat/completions", 1.0, 128, apiKey = "k")
    check ctx.provider == pkUrl
    check ctx.baseUrl == "http://localhost:11434/v1/chat/completions"
    check ctx.path == ""
    check ctx.modelValue == "auto"