; A Scoop shim stays at the same location across updates, even without junctions.
LoginLauncher(root) {
    if RegExMatch(root, "i)^(.+)\\apps\\prettycation\.CapsLayer\\[^\\]+\\app$", &parts) {
        shim := parts[1] "\shims\CapsLayer.cmd"
        if FileExist(shim)
            return shim
    }
    return root "\CapsLayer.cmd"
}

class LoginShortcut {
    static marker := "CapsLayer - Start in tray"

    __New(root, folder) {
        this.path := folder "\CapsLayer.lnk"
        this.target := LoginLauncher(root)
    }

    Enabled() {
        if !FileExist(this.path)
            return false
        try FileGetShortcut(this.path, &target, , &args, &description)
        catch
            return false
        return target = this.target && args == "--tray" && description == LoginShortcut.marker
    }

    Toggle() {
        if this.Enabled() {
            FileDelete(this.path)
            return
        }
        if FileExist(this.path)
            throw Error("启动文件夹已有其他 CapsLayer 快捷方式，请先检查该文件。", , this.path)
        SplitPath(this.target, , &folder)
        FileCreateShortcut(this.target, this.path, folder, "--tray", LoginShortcut.marker, , , , 7)
    }
}
