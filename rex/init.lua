rex.bind("ctrl+m", "pane.send_key", { key = "enter" })

rex.bind("ctrl+z>c",       "client.tab.new")
rex.bind("ctrl+z>n",       "client.tab.next")
rex.bind("ctrl+z>p",       "client.tab.previous")
rex.bind("ctrl+z>shift+n", "client.tab.move", { direction = "forward" })
rex.bind("ctrl+z>shift+p", "client.tab.move", { direction = "backward" })

rex.bind("ctrl+z>s", "pane.split", { direction = "down" })
rex.bind("ctrl+z>v", "pane.split", { direction = "right" })

rex.bind("ctrl+z>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+z>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+z>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+z>l", "pane.focus", { direction = "right" })

rex.bind("ctrl+z>ctrl+z", "pane.send_key", { key = "ctrl+z" })
rex.bind("ctrl+z>z", "pane.send_key", { key = "ctrl+z" })

rex.bind("ctrl+z>[", "pane.copy_mode.enter")
