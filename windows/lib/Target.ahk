; A filename or workspace can also contain a marker. Never guess between two.
SshHostFromTitle(title) {
    first := InStr(title, "[SSH:", true)
    if !first || InStr(title, "[SSH:", true, first + 1)
        return ""
    return RegExMatch(title, "\[SSH:\s*([A-Za-z0-9][A-Za-z0-9_.@-]*)\]", &match) ? match[1] : ""
}
