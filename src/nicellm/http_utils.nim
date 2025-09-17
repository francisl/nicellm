import std/[httpclient, json]

# HTTP abstraction to allow test stubs

type HttpPostFn* = proc (url: string, headers: seq[(string, string)], body: JsonNode): (int, JsonNode)

## Default HTTP POST using std/httpclient; returns (status, parsed JsonNode).
## Override by assigning a different proc to `httpPost` (e.g., in tests).
proc defaultHttpPost(url: string, headers: seq[(string, string)], body: JsonNode): (int, JsonNode) =
  var client = newHttpClient()
  var allHeaders = newHttpHeaders()
  allHeaders["Content-Type"] = "application/json"
  for (k, v) in headers:
    allHeaders[k] = v
  client.headers = allHeaders
  try:
    let resp = client.request(url, httpMethod = HttpPost, body = $body)
    let responseBody = resp.body
    client.close()
    return (int(resp.code), parseJson(responseBody))
  except CatchableError as e:
    client.close()
    return (0, %*{"error": $(e.msg)})

var httpPost*: HttpPostFn = defaultHttpPost
