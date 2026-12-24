package tvbox.engine.core.cache

import java.io.File

/** The Flutter folder picker creates and marks a private leaf per store (cache_folders_io.dart).
 * Never let eviction or clear() run on the selected parent or on an unrelated existing directory. */
object CacheDirectory {
    fun resolve(path: String?, area: String, fallback: File, recreate: Boolean = false): File {
        if (path.isNullOrEmpty()) return fallback
        return runCatching {
            val dir = File(path)
            require(dir.isAbsolute && dir.name == area && dir.parentFile.name == "YingzhouCache")
            require(dir.canonicalFile == File(dir.parentFile.parentFile.canonicalFile, "YingzhouCache/$area"))
            val marker = File(dir, ".yingzhou-cache")
            // Android can evict the entire cache while the app is stopped.
            if (recreate && !marker.exists() && dir.parentFile.parentFile.isDirectory) {
                dir.mkdirs()
                if (dir.list()?.isEmpty() == true) marker.createNewFile()
            }
            require(marker.isFile && marker.canonicalFile == File(dir.canonicalFile, marker.name))
            val probe = File.createTempFile(".write-", ".tmp", dir)
            require(probe.delete())
            dir
        }.getOrDefault(fallback)
    }

    /** Android starts the engine before Flutter, using the same preferences under Context.filesDir. */
    fun embedded(files: File, area: String, fallback: File): File {
        val name = if (area == "stream") "playback" else "general"
        val parent = runCatching { File(files, "$name-cache-location.txt").readText() }.getOrNull()
        if (parent.isNullOrEmpty()) return fallback
        return resolve(File(parent, "YingzhouCache/$area").path, area, fallback, recreate = true)
    }
}
