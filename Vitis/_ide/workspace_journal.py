# 2026-12-18T09:56:16.836340100
import vitis

client = vitis.create_client()
client.set_workspace(path="Vitis")

platform = client.get_component(name="platform")
status = platform.build()

comp = client.get_component(name="app")
comp.build()

status = platform.build()

comp.build()

comp = client.get_component(name="app")
comp.set_app_config(key = "USER_COMPILE_SOURCES", values = ["app.c", "platform.c", "aes.c"])

status = platform.build()

comp = client.get_component(name="app")
comp.build()

comp = client.get_component(name="app")
comp.set_app_config(key = "USER_COMPILE_SOURCES", values = ["app.c", "platform.c", "aes128.c"])

status = platform.build()

comp = client.get_component(name="app")
comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

vitis.dispose()

