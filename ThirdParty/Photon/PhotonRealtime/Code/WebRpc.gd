extends RefCounted
# Simplified port of Photon.Realtime.WebRpc to Godot 4.
# Network layer omitted for single-player use.

class WebRpcResponse:
    var Name: String = ""
    var ResultCode: int = -1
    var Message: String = ""
    var Parameters: Dictionary = {}

    func _init(response: Dictionary) -> void:
        if response.has("UriPath"):
            Name = response["UriPath"]
        if response.has("WebRpcReturnCode"):
            ResultCode = response["WebRpcReturnCode"]
        if response.has("WebRpcParameters"):
            Parameters = response["WebRpcParameters"]
        if response.has("WebRpcReturnMessage"):
            Message = response["WebRpcReturnMessage"]

    func ToStringFull() -> String:
        return "%s=%d: %s \"%s\"" % [Name, ResultCode, str(Parameters), Message]

class WebFlags:
    const HttpForwardConst = 0x01
    const SendAuthCookieConst = 0x02
    const SendSyncConst = 0x04
    const SendStateConst = 0x08

    var WebhookFlags: int = 0

    static var Default = WebFlags.new(0)

    func _init(webhook_flags: int = 0) -> void:
        WebhookFlags = webhook_flags

    var HttpForward: bool:
        get:
            return (WebhookFlags & HttpForwardConst) != 0
        set(value):
            if value:
                WebhookFlags |= HttpForwardConst
            else:
                WebhookFlags &= ~HttpForwardConst

    var SendAuthCookie: bool:
        get:
            return (WebhookFlags & SendAuthCookieConst) != 0
        set(value):
            if value:
                WebhookFlags |= SendAuthCookieConst
            else:
                WebhookFlags &= ~SendAuthCookieConst

    var SendSync: bool:
        get:
            return (WebhookFlags & SendSyncConst) != 0
        set(value):
            if value:
                WebhookFlags |= SendSyncConst
            else:
                WebhookFlags &= ~SendSyncConst

    var SendState: bool:
        get:
            return (WebhookFlags & SendStateConst) != 0
        set(value):
            if value:
                WebhookFlags |= SendStateConst
            else:
                WebhookFlags &= ~SendStateConst