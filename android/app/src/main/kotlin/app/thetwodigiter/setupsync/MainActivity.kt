package app.thetwodigiter.setupsync

import android.app.ActivityManager
import android.app.role.RoleManager
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.net.Uri
import android.os.*
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.Telephony
import android.util.Base64
import androidx.annotation.NonNull
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.*
import java.util.*
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "app.thetwodigiter.setupsync/native"
    private var pendingResult: MethodChannel.Result? = null
    private val SMS_REQUEST_CODE = 42

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "backupSMS" -> Thread { backupSMS(result) }.start()
                "restoreSMS" -> {
                    val json = call.argument<String>("json")!!
                    Thread { restoreSMS(json, result) }.start()
                }
                "isDefaultSmsApp" -> result.success(isDefaultSmsApp())
                "setDefaultSmsApp" -> {
                    pendingResult = result
                    setDefaultSmsApp()
                }
                "backupCallLogs" -> Thread { backupCallLogs(result) }.start()
                "restoreCallLogs" -> {
                    val json = call.argument<String>("json")!!
                    Thread { restoreCallLogs(json, result) }.start()
                }
                "backupContacts" -> Thread { backupContacts(result) }.start()
                "restoreContacts" -> {
                    val json = call.argument<String>("json")!!
                    Thread { restoreContacts(json, result) }.start()
                }
                "backupApps" -> {
                    val configurations = call.argument<List<Map<String, Any>>>("configurations")
                    Thread { backupApps(configurations, result) }.start()
                }
                "getAllApps" -> Thread { getAllApps(result) }.start()
                "toggleAppStatus" -> {
                    val packageName = call.argument<String>("package")!!
                    val enable = call.argument<Boolean>("enable")!!
                    Thread { toggleAppStatus(packageName, enable, result) }.start()
                }
                "restoreApp" -> {
                    val path = call.argument<String>("path")!!
                    val includeData = call.argument<Boolean>("includeData") ?: false
                    Thread { restoreApp(path, includeData, result) }.start()
                }
                "isAppInstalled" -> {
                    val pkg = call.argument<String>("package")!!
                    result.success(isAppInstalled(pkg))
                }
                "getFolderSize" -> {
                    val path = call.argument<String>("path")!!
                    Thread { result.success(getFolderSize(File(path))) }.start()
                }
                "zipFolder" -> {
                    val source = call.argument<String>("source")!!
                    val dest = call.argument<String>("dest")!!
                    Thread { zipFolder(source, dest, result) }.start()
                }
                "verifyZip" -> {
                    val path = call.argument<String>("path")!!
                    Thread { verifyZip(path, result) }.start()
                }
                "unzipFolder" -> {
                    val source = call.argument<String>("source")!!
                    val dest = call.argument<String>("dest")!!
                    Thread { unzipFolder(source, dest, result) }.start()
                }
                "deleteFolderTree" -> {
                    val path = call.argument<String>("path")!!
                    Thread { deleteFolderTree(File(path), result) }.start()
                }
                "uninstallApp" -> {
                    val pkg = call.argument<String>("package")!!
                    uninstallApp(pkg, result)
                }
                "showNotification" -> {
                    val title = call.argument<String>("title") ?: "SetupSync"
                    val message = call.argument<String>("message") ?: ""
                    showNotification(title, message)
                    result.success(true)
                }
                "getStorageInfo" -> result.success(getStorageInfo())
                "getRamInfo" -> result.success(getRamInfo())
                "isRooted" -> result.success(isRooted())
                "executeShell" -> {
                    val command = call.argument<String>("command")!!
                    val useRoot = call.argument<Boolean>("useRoot") ?: false
                    Thread { 
                        val output = runShellCommand(command, useRoot)
                        runOnUiThread { result.success(output) }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isDefaultSmsApp(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            roleManager.isRoleHeld(RoleManager.ROLE_SMS)
        } else {
            Telephony.Sms.getDefaultSmsPackage(this) == packageName
        }
    }

    private fun setDefaultSmsApp() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            if (roleManager.isRoleAvailable(RoleManager.ROLE_SMS)) {
                val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS)
                startActivityForResult(intent, SMS_REQUEST_CODE)
            } else {
                pendingResult?.error("ROLE_ERROR", "SMS role not available", null)
            }
        } else {
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT)
            intent.putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            startActivityForResult(intent, SMS_REQUEST_CODE)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == SMS_REQUEST_CODE) {
            pendingResult?.success(isDefaultSmsApp())
            pendingResult = null
        }
    }

    private fun backupSMS(result: MethodChannel.Result) {
        try {
            val smsList = JSONArray()
            val cursor: Cursor? = contentResolver.query(Telephony.Sms.CONTENT_URI, null, null, null, null)
            cursor?.use {
                while (it.moveToNext()) {
                    val sms = JSONObject()
                    sms.put("address", it.getString(it.getColumnIndexOrThrow(Telephony.Sms.ADDRESS)) ?: "")
                    sms.put("body", it.getString(it.getColumnIndexOrThrow(Telephony.Sms.BODY)) ?: "")
                    sms.put("date", it.getLong(it.getColumnIndexOrThrow(Telephony.Sms.DATE)))
                    sms.put("type", it.getInt(it.getColumnIndexOrThrow(Telephony.Sms.TYPE)))
                    smsList.put(sms)
                }
            }
            runOnUiThread { result.success(smsList.toString()) }
        } catch (e: Exception) {
            runOnUiThread { result.error("SMS_BACKUP_ERROR", e.message, null) }
        }
    }

    private fun restoreSMS(jsonText: String, result: MethodChannel.Result) {
        try {
            val smsArray = JSONArray(jsonText)
            for (i in 0 until smsArray.length()) {
                val sms = smsArray.getJSONObject(i)
                val values = ContentValues()
                values.put(Telephony.Sms.ADDRESS, sms.getString("address"))
                values.put(Telephony.Sms.BODY, sms.getString("body"))
                values.put(Telephony.Sms.DATE, sms.getLong("date"))
                values.put(Telephony.Sms.TYPE, sms.getInt("type"))
                contentResolver.insert(Telephony.Sms.CONTENT_URI, values)
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("SMS_RESTORE_ERROR", e.message, null) }
        }
    }

    private fun backupCallLogs(result: MethodChannel.Result) {
        try {
            val callLogs = JSONArray()
            val cursor: Cursor? = contentResolver.query(CallLog.Calls.CONTENT_URI, null, null, null, null)
            cursor?.use {
                while (it.moveToNext()) {
                    val log = JSONObject()
                    log.put("number", it.getString(it.getColumnIndexOrThrow(CallLog.Calls.NUMBER)) ?: "")
                    log.put("name", it.getString(it.getColumnIndexOrThrow(CallLog.Calls.CACHED_NAME)) ?: "")
                    log.put("date", it.getLong(it.getColumnIndexOrThrow(CallLog.Calls.DATE)))
                    log.put("duration", it.getLong(it.getColumnIndexOrThrow(CallLog.Calls.DURATION)))
                    log.put("type", it.getInt(it.getColumnIndexOrThrow(CallLog.Calls.TYPE)))
                    callLogs.put(log)
                }
            }
            runOnUiThread { result.success(callLogs.toString()) }
        } catch (e: Exception) {
            runOnUiThread { result.error("CALL_LOG_BACKUP_ERROR", e.message, null) }
        }
    }

    private fun restoreCallLogs(jsonText: String, result: MethodChannel.Result) {
        try {
            val logArray = JSONArray(jsonText)
            for (i in 0 until logArray.length()) {
                val log = logArray.getJSONObject(i)
                val values = ContentValues()
                values.put(CallLog.Calls.NUMBER, log.getString("number"))
                values.put(CallLog.Calls.CACHED_NAME, log.optString("name", ""))
                values.put(CallLog.Calls.DATE, log.getLong("date"))
                values.put(CallLog.Calls.DURATION, log.getLong("duration"))
                values.put(CallLog.Calls.TYPE, log.getInt("type"))
                contentResolver.insert(CallLog.Calls.CONTENT_URI, values)
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("CALL_LOG_RESTORE_ERROR", e.message, null) }
        }
    }

    private fun backupContacts(result: MethodChannel.Result) {
        try {
            val contacts = JSONArray()
            val cursor: Cursor? = contentResolver.query(ContactsContract.CommonDataKinds.Phone.CONTENT_URI, null, null, null, null)
            cursor?.use {
                while (it.moveToNext()) {
                    val contact = JSONObject()
                    contact.put("name", it.getString(it.getColumnIndexOrThrow(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)) ?: "")
                    contact.put("number", it.getString(it.getColumnIndexOrThrow(ContactsContract.CommonDataKinds.Phone.NUMBER)) ?: "")
                    contacts.put(contact)
                }
            }
            runOnUiThread { result.success(contacts.toString()) }
        } catch (e: Exception) {
            runOnUiThread { result.error("CONTACTS_BACKUP_ERROR", e.message, null) }
        }
    }

    private fun restoreContacts(jsonText: String, result: MethodChannel.Result) {
        try {
            val contactArray = JSONArray(jsonText)
            for (i in 0 until contactArray.length()) {
                val contact = contactArray.getJSONObject(i)
                val rawContactId = contentResolver.insert(ContactsContract.RawContacts.CONTENT_URI, ContentValues())?.lastPathSegment?.toLong() ?: continue
                
                val nameValues = ContentValues()
                nameValues.put(ContactsContract.Data.RAW_CONTACT_ID, rawContactId)
                nameValues.put(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.StructuredName.CONTENT_ITEM_TYPE)
                nameValues.put(ContactsContract.CommonDataKinds.StructuredName.DISPLAY_NAME, contact.getString("name"))
                contentResolver.insert(ContactsContract.Data.CONTENT_URI, nameValues)

                val phoneValues = ContentValues()
                phoneValues.put(ContactsContract.Data.RAW_CONTACT_ID, rawContactId)
                phoneValues.put(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE)
                phoneValues.put(ContactsContract.CommonDataKinds.Phone.NUMBER, contact.getString("number"))
                phoneValues.put(ContactsContract.CommonDataKinds.Phone.TYPE, ContactsContract.CommonDataKinds.Phone.TYPE_MOBILE)
                contentResolver.insert(ContactsContract.Data.CONTENT_URI, phoneValues)
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("CONTACTS_RESTORE_ERROR", e.message, null) }
        }
    }

    private fun backupApps(configurations: List<Map<String, Any>>?, result: MethodChannel.Result) {
        val configs = configurations ?: return
        try {
            val packageManager = packageManager
            val backupRootDir = File(Environment.getExternalStorageDirectory(), "SetupSync/Backups/Apps")
            if (!backupRootDir.exists()) backupRootDir.mkdirs()

            val results = JSONArray()
            
            for (config in configs) {
                val packageName = config["package"] as String
                val includeData = config["includeData"] as Boolean
                val appInfo = try { packageManager.getApplicationInfo(packageName, 0) } catch (e: Exception) { null } ?: continue
                val appName = appInfo.loadLabel(packageManager).toString()
                val apkSource = File(appInfo.sourceDir)
                val pkgInfo = packageManager.getPackageInfo(packageName, 0)
                val version = pkgInfo.versionName ?: "1.0"
                val fileName = "$packageName.apk"
                val apkDest = File(backupRootDir, fileName)

                val appResult = JSONObject()
                appResult.put("package", packageName)
                appResult.put("name", appName)
                appResult.put("version", version)
                appResult.put("fileName", fileName)

                try {
                    FileInputStream(apkSource).use { input ->
                        FileOutputStream(apkDest).use { output ->
                            input.copyTo(output)
                        }
                    }
                    appResult.put("apkStatus", "SUCCESS")

                    if (includeData && isRooted()) {
                        val dataDir = appInfo.dataDir
                        val dataDest = File(backupRootDir, "$packageName.tar")
                        // Ensure old file is gone
                        if (dataDest.exists()) dataDest.delete()
                        
                        // Use a more robust tar command
                        val tarCommand = "tar -cf \"${dataDest.absolutePath}\" -C \"${dataDir}\" . || exit 1"
                        val success = runRootCommand(tarCommand)
                        
                        // If it failed or result is 0B, try alternative with sh -c
                        if (!success || dataDest.length() == 0L) {
                            if (dataDest.exists()) dataDest.delete()
                            val altCommand = "sh -c 'tar -cf \"${dataDest.absolutePath}\" -C \"${dataDir}\" .'"
                            val altSuccess = runRootCommand(altCommand)
                            appResult.put("dataStatus", if (altSuccess && dataDest.length() > 0) "SUCCESS" else "FAILED")
                        } else {
                            appResult.put("dataStatus", "SUCCESS")
                        }
                    } else {
                        appResult.put("dataStatus", "NOT_REQUESTED")
                    }
                    results.put(appResult)
                } catch (e: Exception) {
                    appResult.put("apkStatus", "FAILED")
                    appResult.put("error", e.message)
                    results.put(appResult)
                }
            }
            runOnUiThread { result.success(results.toString()) }
        } catch (e: Exception) {
            runOnUiThread { result.error("APP_BACKUP_ERROR", e.message, null) }
        }
    }

    private fun getAllApps(result: MethodChannel.Result) {
        try {
            val packageManager = packageManager
            val apps = packageManager.getInstalledApplications(0) // Fast load
            val appList = JSONArray()
            val backupDir = File(Environment.getExternalStorageDirectory(), "SetupSync/Backups/Apps")
            
            val sortedApps = apps.sortedBy { it.loadLabel(packageManager).toString().lowercase() }

            for (app in sortedApps) {
                val info = JSONObject()
                val pkg = app.packageName
                val appName = app.loadLabel(packageManager).toString()
                
                info.put("name", appName)
                info.put("package", pkg)
                info.put("isSystem", (app.flags and ApplicationInfo.FLAG_SYSTEM) != 0)
                info.put("isEnabled", app.enabled)
                
                val backupFile = File(backupDir, "$pkg.apk")
                info.put("lastBackup", if (backupFile.exists()) backupFile.lastModified() else 0)
                info.put("icon", "")

                appList.put(info)
            }
            runOnUiThread { result.success(appList.toString()) }
        } catch (e: Exception) {
            runOnUiThread { result.error("GET_APPS_ERROR", e.message, null) }
        }
    }

    private fun toggleAppStatus(packageName: String, enable: Boolean, result: MethodChannel.Result) {
        try {
            if ((packageManager.getApplicationInfo(packageName, 0).flags and ApplicationInfo.FLAG_SYSTEM) != 0) {
                 if (isRooted()) {
                     val state = if (enable) "enable" else "disable"
                     val success = runRootCommand("pm $state $packageName")
                     runOnUiThread { result.success(success) }
                 } else {
                     runOnUiThread { result.error("ROOT_REQUIRED", "Root access required to toggle system apps", null) }
                 }
                 return
            }
            val state = if (enable) PackageManager.COMPONENT_ENABLED_STATE_ENABLED 
                        else PackageManager.COMPONENT_ENABLED_STATE_DISABLED_USER
            packageManager.setApplicationEnabledSetting(packageName, state, 0)
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("TOGGLE_APP_ERROR", e.message, null) }
        }
    }

    private fun restoreApp(path: String, includeData: Boolean, result: MethodChannel.Result) {
        try {
            val file = File(path)
            if (!file.exists()) {
                runOnUiThread { result.error("FILE_NOT_FOUND", "APK file not found at $path", null) }
                return
            }

            if (isRooted()) {
                val pkgName = packageManager.getPackageArchiveInfo(path, 0)?.packageName
                val success = runRootCommand("pm install -r \"$path\"")
                if (success && includeData && pkgName != null) {
                    val dataBackup = File(file.parent, "$pkgName.tar")
                    if (dataBackup.exists()) {
                        val appInfo = try { packageManager.getApplicationInfo(pkgName, 0) } catch (e: Exception) { null }
                        if (appInfo != null) {
                            runRootCommand("tar -xf \"${dataBackup.absolutePath}\" -C \"${appInfo.dataDir}\"")
                            runRootCommand("chown -R ${appInfo.uid}:${appInfo.uid} \"${appInfo.dataDir}\"")
                        }
                    }
                }
                runOnUiThread { result.success(success) }
            } else {
                val apkUri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
                val intent = Intent(Intent.ACTION_VIEW)
                intent.setDataAndType(apkUri, "application/vnd.android.package-archive")
                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                runOnUiThread { result.success(true) }
            }
        } catch (e: Exception) {
            runOnUiThread { result.error("RESTORE_APP_ERROR", e.message, null) }
        }
    }

    private fun isAppInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun uninstallApp(packageName: String, result: MethodChannel.Result) {
        try {
            if (isRooted()) {
                val success = runRootCommand("pm uninstall $packageName")
                result.success(success)
            } else {
                val intent = Intent(Intent.ACTION_DELETE)
                intent.data = Uri.parse("package:$packageName")
                startActivity(intent)
                result.success(true)
            }
        } catch (e: Exception) {
            result.error("UNINSTALL_ERROR", e.message, null)
        }
    }

    private fun getFolderSize(dir: File): Long {
        if (!dir.exists()) return 0
        var size: Long = 0
        if (dir.isDirectory) {
            dir.listFiles()?.forEach { size += getFolderSize(it) }
        } else {
            size = dir.length()
        }
        return size
    }

    private fun zipFolder(source: String, dest: String, result: MethodChannel.Result) {
        try {
            val sourceFile = File(source)
            ZipOutputStream(BufferedOutputStream(FileOutputStream(dest))).use { zos ->
                zipFile(sourceFile, sourceFile.name, zos)
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("ZIP_ERROR", e.message, null) }
        }
    }

    private fun zipFile(fileToZip: File, fileName: String, zos: ZipOutputStream) {
        if (fileToZip.isHidden) return
        if (fileToZip.isDirectory) {
            val children = fileToZip.listFiles()
            for (childFile in children!!) {
                zipFile(childFile, "$fileName/${childFile.name}", zos)
            }
            return
        }
        FileInputStream(fileToZip).use { fis ->
            val zipEntry = ZipEntry(fileName)
            zos.putNextEntry(zipEntry)
            fis.copyTo(zos)
        }
    }

    private fun verifyZip(path: String, result: MethodChannel.Result) {
        try {
            ZipInputStream(FileInputStream(path)).use { zis ->
                var entry = zis.nextEntry
                while (entry != null) {
                    entry = zis.nextEntry
                }
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("VERIFY_ZIP_ERROR", e.message, null) }
        }
    }

    private fun unzipFolder(source: String, dest: String, result: MethodChannel.Result) {
        try {
            val destDir = File(dest)
            if (!destDir.exists()) destDir.mkdirs()
            ZipInputStream(FileInputStream(source)).use { zis ->
                var entry = zis.nextEntry
                while (entry != null) {
                    val newFile = File(dest, entry.name)
                    if (entry.isDirectory) {
                        newFile.mkdirs()
                    } else {
                        newFile.parentFile?.mkdirs()
                        FileOutputStream(newFile).use { fos ->
                            zis.copyTo(fos)
                        }
                    }
                    entry = zis.nextEntry
                }
            }
            runOnUiThread { result.success(true) }
        } catch (e: Exception) {
            runOnUiThread { result.error("UNZIP_ERROR", e.message, null) }
        }
    }

    private fun deleteFolderTree(dir: File, result: MethodChannel.Result) {
        try {
            val success = dir.deleteRecursively()
            runOnUiThread { result.success(success) }
        } catch (e: Exception) {
            runOnUiThread { result.error("DELETE_ERROR", e.message, null) }
        }
    }

    private fun getStorageInfo(): Map<String, Long> {
        return try {
            val path = Environment.getDataDirectory()
            val stat = StatFs(path.path)
            mapOf(
                "totalStorage" to stat.totalBytes,
                "availStorage" to stat.availableBytes
            )
        } catch (e: Exception) {
            mapOf("totalStorage" to 0L, "availStorage" to 0L)
        }
    }

    private fun getRamInfo(): Map<String, Long> {
        return try {
            val actManager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
            val memInfo = ActivityManager.MemoryInfo()
            actManager.getMemoryInfo(memInfo)
            mapOf(
                "totalRam" to memInfo.totalMem,
                "availRam" to memInfo.availMem
            )
        } catch (e: Exception) {
            mapOf("totalRam" to 0L, "availRam" to 0L)
        }
    }

    private fun showNotification(title: String, message: String) {
        try {
            val channelId = "setupsync_channel"
            val channel = NotificationChannelCompat.Builder(channelId, NotificationManagerCompat.IMPORTANCE_HIGH)
                .setName("SetupSync Notifications")
                .setDescription("Backup and restore progress")
                .build()
            
            NotificationManagerCompat.from(this).createNotificationChannel(channel)

            val builder = NotificationCompat.Builder(this, channelId)
                .setSmallIcon(android.R.drawable.stat_notify_sync)
                .setContentTitle(title)
                .setContentText(message)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)

            if (NotificationManagerCompat.from(this).areNotificationsEnabled()) {
                NotificationManagerCompat.from(this).notify(System.currentTimeMillis().toInt(), builder.build())
            }
        } catch (e: Exception) {}
    }

    private fun runShellCommand(command: String, useRoot: Boolean): String {
        return try {
            val process = Runtime.getRuntime().exec(if (useRoot) "su" else "sh")
            val os = DataOutputStream(process.outputStream)
            val reader = BufferedReader(InputStreamReader(process.inputStream))
            
            os.write(command.toByteArray())
            os.write("\n".toByteArray())
            os.write("exit\n".toByteArray())
            os.flush()
            
            val output = StringBuilder()
            var line: String?
            while (reader.readLine().also { line = it } != null) {
                output.append(line).append("\n")
            }
            process.waitFor()
            output.toString()
        } catch (e: Exception) {
            "Error: ${e.message}"
        }
    }

    private fun isRooted(): Boolean {
        val paths = arrayOf(
            "/system/app/Superuser.apk", "/sbin/su", "/system/bin/su", "/system/xbin/su",
            "/data/local/xbin/su", "/data/local/bin/su", "/system/sd/xbin/su",
            "/system/bin/failsafe/su", "/data/local/su"
        )
        for (path in paths) {
            if (File(path).exists()) return true
        }
        return false
    }

    private fun runRootCommand(command: String): Boolean {
        return try {
            val process = Runtime.getRuntime().exec("su")
            val os = DataOutputStream(process.outputStream)
            
            // Execute command and exit
            os.writeBytes("$command\n")
            os.flush()
            os.writeBytes("exit\n")
            os.flush()
            
            val exitCode = process.waitFor()
            os.close()
            exitCode == 0
        } catch (e: Exception) {
            android.util.Log.e("SetupSync", "Root Command Error: ${e.message}")
            false
        }
    }
}

class SmsReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {}
}
class MmsReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {}
}
class HeadlessSmsSendService : android.app.Service() {
    override fun onBind(intent: Intent): IBinder? = null
}
class ComposeSmsActivity : android.app.Activity()
