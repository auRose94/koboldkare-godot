extends Object
class_name UPersianUtils

# Utility functions for Persian/Arabic text handling.

static func rtl_fix(str: String) -> String:
    # Replace Persian characters that have different forms in Arabic.
    str = str.replace("ی", "ﻱ")
    str = str.replace("ک", "ﻙ")
    # In a full port, you'd use Godot's TextServer to shape the text.
    # For now, we return the string after character replacements.
    # The caller can use is_rtl() to set the layout direction.
    return str

static func is_rtl(str: String) -> bool:
    var is_rtl = false
    for char in str:
        var code = char.unicode_at(0)
        if (code >= 1536 and code <= 1791) or (code >= 65136 and code <= 65279):
            is_rtl = true
            break
    return is_rtl