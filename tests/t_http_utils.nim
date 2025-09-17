import std/[unittest, json]
import nicellm/http_utils

suite "http_utils override":
  test "httpPost can be overridden with a custom proc":
    let saved = httpPost
    httpPost = proc (url: string, headers: seq[(string,string)], body: JsonNode): (int, JsonNode) =
      (201, %*{"ok": true})
    let (status, resp) = httpPost("/", @[], %*{})
    check status == 201
    check resp["ok"].getBool() == true
    httpPost = saved