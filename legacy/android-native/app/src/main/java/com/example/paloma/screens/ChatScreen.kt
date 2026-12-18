package com.example.paloma.screens

import android.graphics.Color
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.widget.*
import com.example.paloma.MainActivity
import com.example.paloma.models.*
import com.example.paloma.widgets.Palette

class ChatScreen(app: MainActivity, private val context: ChatContext, state: Bundle? = null) : Screen(app) {
    override val view: View
    private val conversation=mutableListOf<ChatMessage>()
    private val messages=ui.column(20)
    private val scroll=ui.scroll(messages)
    private val input=EditText(app)
    private val handler=Handler(Looper.getMainLooper())
    private var pending=false
    private var generation=0
    private lateinit var sendButton: ImageButton
    private val suggestions=listOf("Can you explain this step more simply?","What does this preparation term mean?","Which part of the plant does this guide describe?","What precautions are listed?")
    init {
        val texts=state?.getStringArrayList("messages")
        val users=state?.getBooleanArray("users")
        val failures=state?.getBooleanArray("failures")
        texts?.forEachIndexed { i,text -> conversation.add(ChatMessage(text,users?.getOrNull(i) ?: false,failures?.getOrNull(i) ?: false)) }
        val shell=ui.column()
        val top=ui.column(16)
        top.addView(toolbar("PALOMA Assistant",ui.iconButton("plus","New Conversation") {
            generation++; handler.removeCallbacksAndMessages(null); pending=false; conversation.clear(); input.setText(""); render()
        }))
        if(app.chatService.isDemo) top.addView(ui.chip("Demo assistant • sample replies",true))
        context.plant?.let { plant -> top.addView(ui.gap(8)); top.addView(ui.chip("${plant.commonName}${context.step?.let { " • Step ${it.number}" } ?: " • plant context"}")) }
        context.step?.let { step -> top.addView(ui.gap(6)); top.addView(ui.text("${step.title}: ${step.text}",12f,Palette.muted)) }
        // Keep the full step in service context; collapse its preview on compact displays.
        if(context.step!=null) (top.getChildAt(top.childCount-1) as? TextView)?.apply { maxLines=2; ellipsize=android.text.TextUtils.TruncateAt.END }
        shell.addView(top); shell.addView(scroll,LinearLayout.LayoutParams(-1,0,1f))
        val composer=ui.row().apply { setPadding(ui.dp(16),ui.dp(10),ui.dp(12),ui.dp(12)); setBackgroundColor(Palette.ivory) }
        input.apply {
            hint="Ask about this plant…"; textSize=15f; setTextColor(Palette.ink); setHintTextColor(Palette.muted)
            background=ui.background(Color.WHITE,18,true); setPadding(ui.dp(14),ui.dp(12),ui.dp(14),ui.dp(12))
            minLines=1; maxLines=4; minimumHeight=ui.dp(52); gravity=Gravity.TOP
            inputType=android.text.InputType.TYPE_CLASS_TEXT or android.text.InputType.TYPE_TEXT_FLAG_MULTI_LINE or android.text.InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
            contentDescription="Message PALOMA Assistant"
            state?.getString("draft")?.let { setText(it) }
        }
        composer.addView(input,LinearLayout.LayoutParams(0,-2,1f))
        sendButton=ui.iconButton("send","Send message") { send() }; composer.addView(sendButton); shell.addView(composer)
        view=shell; render()
    }
    private fun welcome(): String = if(app.chatService.isDemo) "Hello, curious mind. I'm PALOMA's demo assistant. I can explain the sample guide, plant parts and listed precautions. Reviewed preparation instructions and a chatbot backend are not connected." else "Ask a question about the reviewed plant content."
    private fun render() {
        messages.removeAllViews()
        if(conversation.isEmpty()) {
            bubble(ChatMessage(welcome(),false)); messages.addView(ui.gap(20)); messages.addView(ui.label("A place to start")); messages.addView(ui.gap(12))
            suggestions.forEach { question -> messages.addView(ui.button(question,primary=false) { if(!pending) { input.setText(question); send() } }); messages.addView(ui.gap(8)) }
        }
        conversation.forEach { message -> bubble(message); messages.addView(ui.gap(12)) }
        if(pending) {
            val typing=ui.row(); typing.addView(ProgressBar(app).apply { layoutParams=LinearLayout.LayoutParams(ui.dp(24),ui.dp(24)) })
            typing.addView(ui.text(if(app.chatService.isDemo) "Demo assistant is typing…" else "PALOMA is typing…",13f,Palette.muted).apply { setPadding(ui.dp(12),0,0,0) }); messages.addView(typing)
        }
        sendButton.isEnabled=!pending; sendButton.alpha=if(pending) .4f else 1f
        scroll.post { scroll.fullScroll(View.FOCUS_DOWN) }
    }
    private fun bubble(message: ChatMessage) {
        val holder=ui.column().apply { gravity=if(message.fromUser) Gravity.END else Gravity.START }
        val text=ui.text(message.text,15f,if(message.fromUser) Color.WHITE else Palette.ink).apply {
            background=ui.background(if(message.fromUser) Palette.green else if(message.failed) Palette.amberBg else Color.WHITE,18,!message.fromUser)
            setPadding(ui.dp(16),ui.dp(13),ui.dp(16),ui.dp(13)); setTextIsSelectable(true)
            layoutParams=LinearLayout.LayoutParams(-1,-2).apply { if(message.fromUser) leftMargin=ui.dp(28) else rightMargin=ui.dp(28) }
        }
        holder.addView(text)
        if(message.failed) { holder.addView(ui.gap(8)); holder.addView(ui.button("Retry Response","reset",false) { retry() }) }
        messages.addView(holder)
    }
    private fun send() {
        val text=input.text.toString().trim()
        if(text.isBlank() || pending) return
        if(text.length>2000) { app.message("Please keep your message under 2,000 characters."); return }
        conversation.add(ChatMessage(text,true)); input.setText(""); request(text)
    }
    private fun retry() {
        if(pending) return
        val text=conversation.lastOrNull { it.fromUser }?.text ?: return
        conversation.removeAll { it.failed }; request(text)
    }
    private fun request(text: String) {
        pending=true; val token=++generation; render()
        val task=Runnable {
            app.chatService.reply(text,context,conversation.toList()) { result ->
                handler.post {
                    if(token!=generation || app.isDestroyed) return@post
                    pending=false
                    conversation.add(result.fold({ ChatMessage(it,false) },{ ChatMessage("Couldn't get a response. Check your connection and retry.",false,true) })); render()
                }
            }
        }
        if(app.chatService.isDemo) handler.postDelayed(task,550) else handler.post(task)
    }
    override fun onHide() {
        generation++; handler.removeCallbacksAndMessages(null)
        if(pending) { pending=false; conversation.add(ChatMessage("The response was interrupted. Tap Retry Response to continue.",false,true)); render() }
    }
    override fun save()=Bundle().apply {
        putString("route","chat"); putString("plant",context.plant?.id); putInt("step",context.step?.number ?: 0)
        val snapshot=if(pending) conversation+ChatMessage("The response was interrupted. Tap Retry Response to continue.",false,true) else conversation
        putStringArrayList("messages",ArrayList(snapshot.map { it.text })); putBooleanArray("users",snapshot.map { it.fromUser }.toBooleanArray())
        putBooleanArray("failures",snapshot.map { it.failed }.toBooleanArray()); putString("draft",input.text.toString())
    }
}
