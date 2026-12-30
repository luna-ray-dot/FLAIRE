package com.example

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
            call.respondText(File(folder, name).readText())
        }
    }
}
