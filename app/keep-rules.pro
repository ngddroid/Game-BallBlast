# Blobfall release shrinking.
# With AGP 9's packageScope, R8 may move a Kotlin multifile-facade part (CollectionsKt__*Kt and similar) out of its
# package while the package-private class it extends stays put. The app would crash at launch with
# IllegalAccessError, so these part names are pinned (they still get optimised and shrunk).
-keep,allowoptimization,allowshrinking class kotlin.**Kt__**
