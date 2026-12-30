package demo

import java.io.File
import org.apache.commons.lang3.StringUtils
import org.springframework.web.bind.annotation.GetMapping
import org.springframework.web.bind.annotation.RequestParam
import org.springframework.web.bind.annotation.RestController

@RestController
class ReportController {

    @GetMapping("/list")
    fun list(@RequestParam name: String): String {
        val folder = StringUtils.trimToEmpty(name)
        ProcessBuilder("sh", "-c", "ls reports/$folder").start()
        return "ok"
    }

    @GetMapping("/list-safe")
    fun listSafe(@RequestParam name: String): String {
        val folder = StringUtils.trimToEmpty(name)
        ProcessBuilder("ls", "--", "reports/$folder").start()
        return "ok"
    }

    @GetMapping("/file")
    fun file(@RequestParam name: String): String {
        return File("reports/" + StringUtils.trimToEmpty(name)).readText()
    }

    @GetMapping("/file-safe")
    fun fileSafe(@RequestParam name: String): String {
        return File("reports", File(StringUtils.trimToEmpty(name)).name).readText()
    }
}
