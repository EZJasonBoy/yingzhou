package tvbox.engine.core.cache

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.io.TempDir
import java.io.File

class CacheDirectoryTest {
    @TempDir
    lateinit var files: File

    @Test
    fun `both launchers use the selected stores and preserve unrelated files`() {
        val fallback = File(files, "default")
        val playback = File(files, "视频 盘")
        val general = File(files, "资料")
        val streams = File(playback, "YingzhouCache/stream")
        val data = File(general, "YingzhouCache/data")
        for (leaf in listOf(streams, data)) {
            leaf.mkdirs()
            File(leaf, ".yingzhou-cache").createNewFile()
        }
        File(files, "playback-cache-location.txt").writeText(playback.path)
        File(files, "general-cache-location.txt").writeText(general.path)
        val favorite = File(playback, "favorite.txt").also { it.writeText("keep") }
        assertEquals(data, CacheDirectory.resolve(data.path, "data", fallback))
        assertEquals(streams, CacheDirectory.resolve(streams.path, "stream", fallback))
        val cache = DataCache(CacheDirectory.embedded(files, "data", fallback))
        cache.put("home", "id", "title")
        assertEquals("title", DataCache(data).get("home", "id")?.text)
        val store = StreamStore(CacheDirectory.embedded(files, "stream", fallback))
        store.partFile("film", "part").writeText("video")
        assertTrue(store.commit("film", "part"))
        assertEquals("video", File(streams, "film/part").readText())
        cache.clear()
        store.clear()
        assertEquals("keep", favorite.readText())
        assertEquals(streams, CacheDirectory.embedded(files, "stream", fallback))
    }

    @Test
    fun `missing volumes and unmarked folders cannot be used for eviction`() {
        val fallback = File(files, "default")
        assertEquals(fallback, CacheDirectory.embedded(files, "stream", fallback))
        File(files, "playback-cache-location.txt").writeText(files.path)
        val stream = File(files, "YingzhouCache/stream").apply { mkdirs() }
        File(stream, "home.txt").writeText("private")
        assertEquals(fallback, CacheDirectory.embedded(files, "stream", fallback))
        assertEquals(fallback, CacheDirectory.resolve(files.path, "stream", fallback))
        File(stream, "home.txt").delete()
        assertEquals(stream, CacheDirectory.embedded(files, "stream", fallback))
        assertTrue(File(stream, ".yingzhou-cache").isFile)
    }
}
