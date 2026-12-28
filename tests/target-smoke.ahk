#Requires AutoHotkey v2.0
#Include ..\windows\lib\Target.ahk

; Resolve a fresh target for each press, including a local window between remotes.
cases := [
    ["main.py - project [SSH: gpu-01] - Visual Studio Code", "gpu-01"],
    ["main.py - project - Visual Studio Code", ""],
    ["[SSH:10.0.0.1-2222]", "10.0.0.1-2222"],
    ["[SSH:   User@Dev_box.example]", "User@Dev_box.example"],
    ["[WSL: Ubuntu]", ""],
    ["[SSH: ]", ""],
    ["[SSH: -oProxyCommand]", ""],
    ['[SSH: host"arg]', ""],
    ["[SSH: host;cmd]", ""],
    ["[SSH: host name]", ""],
    ["[SSH: unfinished", ""],
    ["[SSH: file] - project [SSH: actual]", ""]
]
for pair in cases {
    actual := SshHostFromTitle(pair[1])
    if !(actual == pair[2]) {
        FileAppend("Unexpected SSH target for " pair[1] ": " actual, "**")
        ExitApp(1)
    }
}
ExitApp(0)
