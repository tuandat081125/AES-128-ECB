# 2026-12-17T23:34:57.393757700
import vitis

client = vitis.create_client()
client.set_workspace(path="Vitis")

platform = client.create_platform_component(name = "platform",hw_design = "$COMPONENT_LOCATION/../../platform_design_wrapper.xsa",os = "standalone",cpu = "microblaze_0",domain_name = "standalone_microblaze_0",compiler = "gcc")

comp = client.create_app_component(name="app",platform = "$COMPONENT_LOCATION/../platform/export/platform/platform.xpfm",domain = "standalone_microblaze_0",template = "hello_world")

comp = client.get_component(name="app")
comp.set_app_config(key = "USER_COMPILE_SOURCES", values = ["app.c", "platform.c"])

platform = client.get_component(name="platform")
status = platform.build()

comp = client.get_component(name="app")
comp.build()

vitis.dispose()

