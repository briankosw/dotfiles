rex.bind("ctrl+a>r", "client.config.reload")

rex.bind("ctrl+a>h", "pane.split", { direction = "right" })
rex.bind("ctrl+a>v", "pane.split", { direction = "down" })
rex.bind("ctrl+h", "pane.focus", { direction = "left", wrap = false })
rex.bind("ctrl+j", "pane.focus", { direction = "down", wrap = false })
rex.bind("ctrl+k", "pane.focus", { direction = "up", wrap = false })
rex.bind("ctrl+l", "pane.focus", { direction = "right", wrap = false })

rex.bind("ctrl+a>z", "pane.zoom")
