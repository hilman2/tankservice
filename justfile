version := `sed -n 's/^## Version: //p' TankService/TankService.toc`
archive := "dist/TankService-" + version + "-forever.zip"

fast:
    luac5.1 -p TankService/*.lua tests/*.lua
    luacheck -q TankService tests
    lua5.1 tests/tankservice.lua

package: fast
    mkdir -p dist
    zip -q -X -FS {{archive}} TankService/*.toc TankService/*.lua
    unzip -t {{archive}}
