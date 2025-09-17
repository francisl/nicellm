import std/unittest
import nicellm/types

suite "types":
  test "construct ChatMessage and ChatResponse types":
    let m = ChatMessage(role: "user", content: "Hello")
    check m.role == "user"
    check m.content == "Hello"

    let choice = ChatResponseChoice(index: 0, message: m, finish_reason: "stop")
    check choice.index == 0

    let resp = ChatResponse(id: "id", objectType: "chat.completion", created: 0, model: "gpt", choices: @[choice])
    check resp.model == "gpt"