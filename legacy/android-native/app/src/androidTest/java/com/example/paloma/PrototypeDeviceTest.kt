package com.example.paloma

import android.content.Intent
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.espresso.Espresso.onView
import androidx.test.espresso.action.ViewActions.*
import androidx.test.espresso.assertion.ViewAssertions.matches
import androidx.test.espresso.matcher.ViewMatchers.*
import org.hamcrest.Matchers.allOf
import com.example.paloma.models.*
import com.example.paloma.services.LocalStore
import com.example.paloma.screens.PreviewScreen
import com.example.paloma.widgets.GlbLoader
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.exifinterface.media.ExifInterface
import com.example.paloma.services.ImageService
import com.example.paloma.services.SpeechService
import com.example.paloma.data.PlantCatalog

@RunWith(AndroidJUnit4::class)
class PrototypeDeviceTest {
    private val context get() = InstrumentationRegistry.getInstrumentation().targetContext
    @Test fun localPersistenceSurvivesRepositoryRecreationAndDeletesPhotos() {
        val store=LocalStore(context)
        val id="test-${System.currentTimeMillis()}"
        val folder=File(context.filesDir,"scans").apply { mkdirs() }
        val file=File(folder,"$id.jpg").apply { writeText("test fixture") }
        val bookmarked=store.bookmarks().contains("lagundi")
        store.toggleBookmark("lagundi")
        val result=IdentificationResult(IdentificationStatus.UNCERTAIN,isDemo=true,message="Demo result — classifier not connected")
        store.add(ScanEntry(id,file.absolutePath,1000,result))
        val reopened=LocalStore(context)
        assertEquals(!bookmarked,reopened.bookmarks().contains("lagundi"))
        assertEquals(result,reopened.history().find { it.id==id }!!.result)
        reopened.delete(id); assertFalse(file.exists()); assertNull(reopened.history().find { it.id==id })
        reopened.toggleBookmark("lagundi")
    }
    @Test fun bundledModelIsValidRenderableGeometryAndMalformedAssetFails() {
        val meshes=context.assets.open("models/botanical-demo.glb").use { GlbLoader.load(it.readBytes()) }
        assertEquals(4,meshes.size); assertTrue(meshes.all { it.count>0 && it.count%3==0 })
        assertTrue(runCatching { GlbLoader.load(ByteArray(12)) }.isFailure)
    }
    @Test fun imageImportHonorsExifOrientationAndStoresPrivateCopy() {
        val source=File(context.cacheDir,"rotated-test.jpg")
        val bitmap=Bitmap.createBitmap(180,320,Bitmap.Config.ARGB_8888)
        source.outputStream().use { bitmap.compress(Bitmap.CompressFormat.JPEG,90,it) }; bitmap.recycle()
        ExifInterface(source).apply { setAttribute(ExifInterface.TAG_ORIENTATION,ExifInterface.ORIENTATION_ROTATE_90.toString()); saveAttributes() }
        val done=CountDownLatch(1); var imported: Result<File>?=null
        ImageService.import(context,Uri.fromFile(source)) { result -> imported=result; done.countDown() }
        assertTrue(done.await(20,TimeUnit.SECONDS))
        val file=imported!!.getOrThrow(); val decoded=BitmapFactory.decodeFile(file.absolutePath)
        assertEquals(320,decoded.width); assertEquals(180,decoded.height)
        assertEquals(File(context.filesDir,"scans").canonicalFile,file.canonicalFile.parentFile)
        decoded.recycle(); file.delete(); source.delete()
    }
    @Test fun landingNavigationSearchAndSavedEmptyStateWork() {
        val store=LocalStore(context); store.welcomed=false
        ActivityScenario.launch<MainActivity>(Intent(context,MainActivity::class.java)).use {
            onView(withText("Get Started")).perform(scrollTo(),click())
            onView(withText("What plant did you find today?")).check(matches(isDisplayed()))
            onView(withContentDescription("Library")).perform(click())
            onView(withContentDescription("Search plant library")).perform(replaceText("VITEX"),closeSoftKeyboard())
            onView(withText("Lagundi")).check(matches(isDisplayed()))
            onView(withContentDescription("Settings")).perform(click())
            onView(withContentDescription("Library")).perform(click())
            onView(withContentDescription("Search plant library")).check(matches(withText("VITEX")))
            onView(withContentDescription("Search plant library")).perform(replaceText("no-such-plant"),closeSoftKeyboard())
            onView(withText("No plants found")).check(matches(isDisplayed()))
        }
    }
    @Test fun demoPhotoFlowHistoryAndPlantStepChatContextWork() {
        LocalStore(context).welcomed=true
        val photo=File(File(context.filesDir,"scans").apply { mkdirs() },"device-flow-${System.currentTimeMillis()}.jpg")
        context.assets.open("plants/lagundi.jpg").use { source -> photo.outputStream().use { source.copyTo(it) } }
        ActivityScenario.launch<MainActivity>(Intent(context,MainActivity::class.java)).use { scenario ->
            scenario.onActivity { it.push(PreviewScreen(it,photo.absolutePath,"gallery")) }
            onView(withText("Ready to identify?")).perform(scrollTo()).check(matches(isDisplayed()))
            onView(withText("Identify Plant")).perform(scrollTo(),click())
            Thread.sleep(1300)
            onView(withText("We couldn't confidently identify this plant.")).perform(scrollTo()).check(matches(isDisplayed()))
            onView(withText("Browse Plant Library")).perform(scrollTo(),click())
            onView(withText("Lagundi")).perform(click())
            onView(withText("Preparation")).perform(scrollTo(),click())
            onView(allOf(withText("Ask about this step"),withParent(hasDescendant(withText("Confirm the plant"))))).perform(scrollTo(),click())
            onView(withText("Lagundi • Step 1")).check(matches(isDisplayed()))
            onView(withText("Can you explain this step more simply?")).perform(scrollTo(),click())
            Thread.sleep(900)
            onView(withContentDescription("Message PALOMA Assistant")).check(matches(isDisplayed()))
        }
        LocalStore(context).history().filter { it.imagePath==photo.absolutePath }.forEach { LocalStore(context).delete(it.id) }
    }
    @Test fun unsubmittedPhotoSurvivesActivityRecreationAndIsDeletedWhenLeaving() {
        LocalStore(context).welcomed=true
        val photo=File(File(context.filesDir,"scans").apply { mkdirs() },"recreation-${System.currentTimeMillis()}.jpg")
        context.assets.open("plants/lagundi.jpg").use { source -> photo.outputStream().use { source.copyTo(it) } }
        ActivityScenario.launch<MainActivity>(Intent(context,MainActivity::class.java)).use { scenario ->
            scenario.onActivity { it.push(PreviewScreen(it,photo.absolutePath,"gallery")) }
            scenario.recreate()
            assertTrue(photo.exists())
            onView(withText("Ready to identify?")).perform(scrollTo()).check(matches(isDisplayed()))
            onView(withContentDescription("Back")).perform(scrollTo(),click())
            assertFalse(photo.exists())
        }
    }
    @Test fun deviceSpeechStartsGuideStepOrReportsAnActionableVoiceError() {
        val instrumentation=InstrumentationRegistry.getInstrumentation()
        lateinit var speech: SpeechService
        var spoken: Int?=null; var error: String?=null
        val reported=CountDownLatch(1)
        instrumentation.runOnMainSync {
            speech=SpeechService(context,LocalStore(context))
            speech.onActiveStep={ step -> if(step!=null) { spoken=step; reported.countDown() } }
            speech.onError={ message -> error=message; reported.countDown() }
        }
        try {
            var available=false
            repeat(30) {
                instrumentation.runOnMainSync { available=speech.voices().isNotEmpty() }
                if(!available) Thread.sleep(100)
            }
            instrumentation.runOnMainSync { speech.play(listOf(PlantCatalog.plants.first().guide!!.steps.first())) }
            assertTrue("The engine must signal narration or a clear voice error",reported.await(20,TimeUnit.SECONDS))
            if(available) assertEquals("Installed voice should narrate the selected step",1,spoken)
            else assertTrue(error?.isNotBlank()==true)
        } finally { instrumentation.runOnMainSync { speech.shutdown() } }
    }
}
