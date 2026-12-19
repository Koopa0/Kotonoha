package android.content

import android.net.Uri
import java.io.OutputStream

class ContentResolver {
    fun openOutputStream(uri: Uri): OutputStream? = null

    fun openOutputStream(uri: Uri, mode: String): OutputStream? = null
}
