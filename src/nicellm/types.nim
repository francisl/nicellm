type
  ChatMessage* = object
    role*: string
    content*: string

  ChatResponseChoice* = object
    index*: int
    message*: ChatMessage
    finish_reason*: string

  ChatResponse* = object
    id*: string
    objectType*: string
    created*: int64
    model*: string
    choices*: seq[ChatResponseChoice]
