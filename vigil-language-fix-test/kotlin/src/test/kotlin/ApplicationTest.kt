package com.example

import io.ktor.client.request.get
import io.ktor.client.statement.bodyAsText
import io.ktor.server.testing.testApplication
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals

class ApplicationTest {
    private val folder = Files.createTempDirectory("notes").toFile().apply { resolve("a.txt").writeText("tea") }

    @Test fun testRoot() = testApplication {
        application { module(folder) }
        assertEquals("Hello World!", client.get("/").bodyAsText())
    }

    @Test fun testFile() = testApplication {
        application { module(folder) }
        assertEquals("tea", client.get("/file?name=a.txt").bodyAsText())
    }
}
