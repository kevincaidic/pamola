package com.example.paloma.widgets

import android.content.Context
import android.opengl.GLES20.*
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.view.MotionEvent
import android.view.ScaleGestureDetector
import org.json.JSONObject
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

data class ModelMesh(val vertices: FloatBuffer, val normals: FloatBuffer, val count: Int, val color: FloatArray)

/** glTF 2.0 static mesh loader for baked POSITION/NORMAL triangle geometry.
 * Textures, animation, compressed meshes and node transforms require a production renderer. */
object GlbLoader {
    fun load(bytes: ByteArray): List<ModelMesh> {
        val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
        require(buffer.int == 0x46546c67 && buffer.int == 2 && buffer.int == bytes.size) { "Invalid GLB header" }
        val jsonSize = buffer.int
        require(buffer.int == 0x4e4f534a) { "Missing GLB JSON chunk" }
        val jsonBytes = ByteArray(jsonSize).also { buffer.get(it) }
        val json = JSONObject(String(jsonBytes, Charsets.UTF_8))
        val binarySize = buffer.int
        require(buffer.int == 0x004e4942 && binarySize <= buffer.remaining()) { "Missing GLB geometry chunk" }
        val binary = ByteArray(binarySize).also { buffer.get(it) }
        val data = ByteBuffer.wrap(binary).order(ByteOrder.LITTLE_ENDIAN)
        require((json.optJSONArray("extensionsRequired")?.length() ?: 0) == 0) { "Compressed or extended GLB assets need a compatible renderer." }
        val nodes = json.getJSONArray("nodes")
        for (i in 0 until nodes.length()) {
            val node = nodes.getJSONObject(i)
            require(!node.has("matrix") && !node.has("translation") && !node.has("rotation") && !node.has("scale") && !node.has("skin")) { "Bake model transforms before exporting." }
        }
        fun readVector(accessorId: Int): FloatArray {
            val accessor = json.getJSONArray("accessors").getJSONObject(accessorId)
            require(accessor.getInt("componentType") == 5126 && accessor.getString("type") == "VEC3" && !accessor.has("sparse"))
            val view = json.getJSONArray("bufferViews").getJSONObject(accessor.getInt("bufferView"))
            val start = view.optInt("byteOffset") + accessor.optInt("byteOffset")
            val stride = view.optInt("byteStride", 12)
            return FloatArray(accessor.getInt("count") * 3) { i -> data.getFloat(start + (i / 3) * stride + (i % 3) * 4) }
        }
        val meshes = mutableListOf<Triple<FloatArray, FloatArray, FloatArray>>()
        val sourceMeshes = json.getJSONArray("meshes")
        for (i in 0 until sourceMeshes.length()) {
            val primitives = sourceMeshes.getJSONObject(i).getJSONArray("primitives")
            for (p in 0 until primitives.length()) {
                val primitive = primitives.getJSONObject(p)
                require(primitive.optInt("mode", 4) == 4 && !primitive.has("targets"))
                val attributes = primitive.getJSONObject("attributes")
                var positions = readVector(attributes.getInt("POSITION"))
                var normals = readVector(attributes.getInt("NORMAL"))
                if (primitive.has("indices")) {
                    val accessor = json.getJSONArray("accessors").getJSONObject(primitive.getInt("indices"))
                    val view = json.getJSONArray("bufferViews").getJSONObject(accessor.getInt("bufferView"))
                    val start = view.optInt("byteOffset") + accessor.optInt("byteOffset")
                    val type = accessor.getInt("componentType")
                    val indices = IntArray(accessor.getInt("count")) { k -> when(type) { 5121 -> data.get(start+k).toInt() and 255; 5123 -> data.getShort(start+k*2).toInt() and 65535; 5125 -> data.getInt(start+k*4); else -> error("Unsupported index type") } }
                    positions = FloatArray(indices.size * 3) { k -> positions[indices[k/3]*3+k%3] }
                    normals = FloatArray(indices.size * 3) { k -> normals[indices[k/3]*3+k%3] }
                }
                val material = json.optJSONArray("materials")?.optJSONObject(primitive.optInt("material", -1))?.optJSONObject("pbrMetallicRoughness")
                require(material?.has("baseColorTexture") != true) { "Textured models need a production renderer." }
                val color = material?.optJSONArray("baseColorFactor")
                meshes.add(Triple(positions, normals, FloatArray(4) { k -> color?.optDouble(k, 1.0)?.toFloat() ?: 1f }))
            }
        }
        require(meshes.isNotEmpty())
        val low = FloatArray(3) { Float.POSITIVE_INFINITY }; val high = FloatArray(3) { Float.NEGATIVE_INFINITY }
        meshes.forEach { (vertices,_,_) -> vertices.forEachIndexed { i, f -> low[i%3] = minOf(low[i%3], f); high[i%3] = maxOf(high[i%3], f) } }
        val extent = (0..2).maxOf { high[it] - low[it] }.coerceAtLeast(.001f)
        fun floats(array: FloatArray) = ByteBuffer.allocateDirect(array.size*4).order(ByteOrder.nativeOrder()).asFloatBuffer().apply { put(array); position(0) }
        return meshes.map { (positions, normals, color) ->
            positions.indices.forEach { i -> positions[i] = (positions[i] - (low[i%3]+high[i%3])/2) * 2f / extent }
            ModelMesh(floats(positions), floats(normals), positions.size/3, color)
        }
    }
}

class PlantModelView(context: Context, meshes: List<ModelMesh>, private val onReady: () -> Unit, private val onError: (String) -> Unit) : GLSurfaceView(context) {
    private val scene = Scene(meshes)
    private var lastX = 0f; private var lastY = 0f
    private val scale = ScaleGestureDetector(context, object : ScaleGestureDetector.SimpleOnScaleGestureListener() {
        override fun onScale(detector: ScaleGestureDetector): Boolean { zoom(detector.scaleFactor); return true }
    })
    init { setEGLContextClientVersion(2); preserveEGLContextOnPause = true; setRenderer(scene); contentDescription = "Interactive demo botanical model. Drag to rotate and pinch to zoom." }
    fun zoom(factor: Float) { scene.zoom = (scene.zoom * factor).coerceIn(.6f, 2.4f) }
    fun reset() { scene.yaw = -25f; scene.pitch = 8f; scene.zoom = 1f }
    fun autoRotate(enabled: Boolean) { scene.auto = enabled }
    override fun onTouchEvent(event: MotionEvent): Boolean {
        parent?.requestDisallowInterceptTouchEvent(true); scale.onTouchEvent(event)
        if (event.actionMasked == MotionEvent.ACTION_MOVE && event.pointerCount == 1 && !scale.isInProgress) {
            scene.yaw += (event.x-lastX)*.45f; scene.pitch = (scene.pitch+(event.y-lastY)*.3f).coerceIn(-65f,65f)
        }
        lastX = event.x; lastY = event.y
        if (event.actionMasked == MotionEvent.ACTION_UP) { parent?.requestDisallowInterceptTouchEvent(false); performClick() }
        return true
    }
    override fun performClick(): Boolean { super.performClick(); return true }
    private inner class Scene(private val meshes: List<ModelMesh>) : Renderer {
        @Volatile var yaw = -25f; @Volatile var pitch = 8f; @Volatile var zoom = 1f; @Volatile var auto = false
        private var program = 0; private var ratio = 1f; private var reported = false; private var broken = false
        private var time = 0L
        override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
            reported = false; broken = false
            runCatching {
                val vertex = shader(GL_VERTEX_SHADER, "attribute vec3 aPosition; attribute vec3 aNormal; uniform mat4 uMvp; uniform mat4 uModel; varying vec3 vNormal; void main(){gl_Position=uMvp*vec4(aPosition,1.0);vNormal=mat3(uModel)*aNormal;}")
                val fragment = shader(GL_FRAGMENT_SHADER, "precision mediump float; varying vec3 vNormal; uniform vec4 uColor; void main(){float light=0.48+0.52*abs(dot(normalize(vNormal),normalize(vec3(0.4,0.8,0.6))));gl_FragColor=vec4(uColor.rgb*light,1.0);}")
                program = glCreateProgram(); glAttachShader(program,vertex); glAttachShader(program,fragment); glLinkProgram(program)
                val status = IntArray(1); glGetProgramiv(program,GL_LINK_STATUS,status,0); check(status[0] != 0) { glGetProgramInfoLog(program) }
                glDeleteShader(vertex); glDeleteShader(fragment)
                glEnable(GL_DEPTH_TEST); glClearColor(247f/255,248f/255,242f/255,1f)
            }.onFailure { broken = true; post { onError("The 3D renderer couldn't start. Please retry.") } }
        }
        private fun shader(type: Int, source: String): Int {
            val id = glCreateShader(type); glShaderSource(id,source); glCompileShader(id)
            val status = IntArray(1); glGetShaderiv(id,GL_COMPILE_STATUS,status,0); check(status[0] != 0) { glGetShaderInfoLog(id) }; return id
        }
        override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) { glViewport(0,0,width,height); ratio = width.toFloat()/height.coerceAtLeast(1) }
        override fun onDrawFrame(gl: GL10?) {
            if (broken) return
            val now = System.nanoTime()
            if (auto && time > 0) yaw += ((now-time)/1e9f).coerceAtMost(.1f)*16
            time = now
            glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT); glUseProgram(program)
            val model=FloatArray(16);val view=FloatArray(16);val projection=FloatArray(16);val temp=FloatArray(16);val mvp=FloatArray(16)
            Matrix.setIdentityM(model,0);Matrix.rotateM(model,0,pitch,1f,0f,0f);Matrix.rotateM(model,0,yaw,0f,1f,0f);Matrix.scaleM(model,0,zoom,zoom,zoom)
            Matrix.setLookAtM(view,0,0f,0f,3.8f,0f,0f,0f,0f,1f,0f)
            Matrix.perspectiveM(projection,0,42f,ratio,.1f,20f);Matrix.multiplyMM(temp,0,view,0,model,0);Matrix.multiplyMM(mvp,0,projection,0,temp,0)
            glUniformMatrix4fv(glGetUniformLocation(program,"uMvp"),1,false,mvp,0);glUniformMatrix4fv(glGetUniformLocation(program,"uModel"),1,false,model,0)
            val position=glGetAttribLocation(program,"aPosition");val normal=glGetAttribLocation(program,"aNormal")
            glEnableVertexAttribArray(position);glEnableVertexAttribArray(normal)
            meshes.forEach { mesh -> glVertexAttribPointer(position,3,GL_FLOAT,false,0,mesh.vertices);glVertexAttribPointer(normal,3,GL_FLOAT,false,0,mesh.normals);glUniform4fv(glGetUniformLocation(program,"uColor"),1,mesh.color,0);glDrawArrays(GL_TRIANGLES,0,mesh.count) }
            if (!reported) { reported = true; if (glGetError() == GL_NO_ERROR) post { onReady() } else { broken = true; post { onError("This device couldn't display the model. Retry to reload it.") } } }
        }
    }
}
