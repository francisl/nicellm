# nicellm

Connect to different LLM providers through one tiny, provider-agnostic API (in Nim). Inspired by `litellm`, with a minimal surface that speaks OpenAI Chat Completions.

### What this is
- A single `completion` call that routes based on the model string:
  - `openai/...` → OpenAI
  - `openrouter/...` → OpenRouter (model names like `openai/gpt-4o`, `anthropic/claude-...`)
  - `anthropic/...` → Anthropic (normalized to OpenAI-shaped JSON)
  - `localhost/...` → local OpenAI-compatible servers (e.g., LM Studio)
  - Full URL (e.g., `http://localhost:1234/v1/chat/completions`) → used as-is
- Consistent OpenAI-style JSON response (even for Anthropic).
- Simple to test by swapping the HTTP function.

### Install
Requires Nim >= 2.2.4.

Using Nimble (local checkout):

```bash
# From project root
nimble develop
# or install into your Nimble path
nimble install
```

As a dependency in your `.nimble`:

```
requires "nim >= 2.2.4"
# if published, add: requires "nicellm >= 0.1.0"
```

### Environment variables
- **OpenAI**: `OPENAI_API_KEY`, optional `OPENAI_BASE_URL`
- **OpenRouter**: `OPENROUTER_API_KEY`, optional `OPENROUTER_HTTP_REFERER`, `OPENROUTER_X_TITLE`
- **Anthropic**: `ANTHROPIC_API_KEY`, optional `ANTHROPIC_VERSION` (default `2023-06-01`)
- **Local/URL**: `NICELLM_API_KEY` or `API_KEY` if your server expects `Authorization`
- **LM Studio**: optional `LMSTUDIO_BASE_URL` or `LOCAL_LLM_URL` (default `http://localhost:1234/v1`)

### Basic usage

```nim
import std/json
import nicellm

let messages = @[
  ChatMessage(role: "system", content: "You are helpful."),
  ChatMessage(role: "user", content: "Say hello")
]

let resp = completion("openai/gpt-4o", messages)
# Access the assistant content
let text = resp["choices"][0]["message"]["content"].getStr()
```

### Examples

#### 1) LM Studio (local OpenAI-compatible server)
LM Studio exposes an OpenAI-compatible API at `http://localhost:1234/v1` when you enable the server.

```nim
let resp = completion("localhost/lmstudio", messages)
```

- Optionally customize base URL:
```nim
let resp = completion("localhost/lmstudio", messages, baseUrl = "http://localhost:1234/v1")
```

#### 2) OpenAI
Set `OPENAI_API_KEY` in your environment.

```nim
let resp = completion("openai/gpt-4o", messages)
```

- Custom base URL (Azure/OpenAI proxy):
```nim
let resp = completion("openai/gpt-4o", messages, baseUrl = "https://api.openai.com/v1")
```

#### 3) OpenRouter
Set `OPENROUTER_API_KEY` in your environment. Model names are fully qualified.

```nim
let resp = completion("openrouter/anthropic/claude-3.5-sonnet", messages)
```

#### 4) Direct URL
Use a full URL to hit any OpenAI-compatible endpoint directly.

```nim
let resp = completion("http://localhost:11434/v1/chat/completions", messages)
```

### Testing
You can replace the HTTP layer for deterministic tests:

```nim
import std/json
import nicellm

httpPost = proc (url: string, headers: seq[(string,string)], body: JsonNode): (int, JsonNode) =
  let echo = body["messages"][^1]["content"].getStr()
  (200, %*{
    "id": "cmpl-test",
    "object": "chat.completion",
    "created": 0,
    "model": body["model"],
    "choices": [ %*{
      "index": 0,
      "message": {"role": "assistant", "content": "echo: " & echo},
      "finish_reason": "stop"
    } ]
  })
```

### API surface
- `proc completion(model: string, messages: seq[ChatMessage], temperature = 1.0, maxTokens = 1024, baseUrl = "", apiKey = ""): JsonNode`
- `type ChatMessage = object { role, content }`
- `var httpPost: HttpPostFn` to override HTTP implementation
- `var lastRequest: (url, headers, body)` for debugging/tests

### License
MIT
