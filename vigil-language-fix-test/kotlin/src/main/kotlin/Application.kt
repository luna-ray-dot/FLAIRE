package com.example

import io.ktor.http.HttpStatusCode
import io.ktor.server.application.Application
import io.ktor.server.response.respondText
import io.ktor.server.routing.get
import io.ktor.server.routing.routing
import java.io.File

fun Application.module(folder: File) {
    routing {
        get("/") { call.respondText("Hello World!") }
        get("/file") {
            val name = call.request.queryParameters["name"].orEmpty()
            val base = folder.canonicalFile
            if (name.isEmpty()) {
                call.respondText(base.list().orEmpty().sorted().joinToString("\n"))
                return@get
            }
            val target = File(base, name).canonicalFile
            if (name.isEmpty() || name.contains('\u0000') ||
                !target.path.startsWith(base.path + File.separator) || !target.isFile
            ) {
                call.respondText("Not found", status = HttpStatusCode.NotFound)
                return@get
            }
            call.respondText(target.readText())
        }
    }
}
