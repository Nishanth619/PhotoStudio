import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const WHATSAPP_TOKEN       = Deno.env.get("WHATSAPP_ACCESS_TOKEN")!
const WHATSAPP_PHONE_ID    = Deno.env.get("WHATSAPP_PHONE_NUMBER_ID")!
const RESEND_API_KEY       = Deno.env.get("RESEND_API_KEY")!
const FROM_EMAIL           = "notifications@yourdomain.com"

serve(async (req) => {
  const body = await req.json()
  const { type } = body

  try {
    if (type === "gallery_shared") {
      const { client_name, client_phone, client_email, project_name, share_link, share_pin } = body

      const whatsappMsg = `Hi ${client_name}! 📸\n\nYour photos from *${project_name}* are ready to view.\n\nTap here to see your gallery:\nhttps://yourdomain.com/gallery/${share_link}\n\n*PIN:* ${share_pin}\n\nThis link is valid for 6 months. Happy selecting! 🎉`

      // Send WhatsApp
      if (client_phone) {
        await sendWhatsApp(client_phone, whatsappMsg)
      }

      // Send Email
      if (client_email) {
        await sendEmail({
          to: client_email,
          subject: `Your photos from ${project_name} are ready! 📸`,
          html: gallerySharedEmail({ client_name, project_name, share_link, share_pin }),
        })
      }
    }

    if (type === "selection_complete") {
      const { photographer_phone, photographer_email, client_name, project_name, selected_count, important_count } = body

      const whatsappMsg = `✅ *${client_name}* has completed photo selection for *${project_name}*.\n\n📷 ${selected_count} photos selected\n⭐ ${important_count} marked as important\n\nOpen PhotoStudio to view their choices.`

      if (photographer_phone) await sendWhatsApp(photographer_phone, whatsappMsg)
      if (photographer_email) {
        await sendEmail({
          to: photographer_email,
          subject: `${client_name} completed their photo selection`,
          html: selectionCompleteEmail({ client_name, project_name, selected_count, important_count }),
        })
      }
    }

    return new Response(JSON.stringify({ success: true }), {
      headers: { "Content-Type": "application/json" },
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    })
  }
})

async function sendWhatsApp(phone: string, message: string) {
  const res = await fetch(
    `https://graph.facebook.com/v18.0/${WHATSAPP_PHONE_ID}/messages`,
    {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${WHATSAPP_TOKEN}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: phone.replace(/\D/g, ""),
        type: "text",
        text: { body: message },
      }),
    }
  )
  if (!res.ok) throw new Error(`WhatsApp error: ${await res.text()}`)
}

async function sendEmail({ to, subject, html }: { to: string; subject: string; html: string }) {
  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      "Authorization": `Bearer ${RESEND_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ from: FROM_EMAIL, to, subject, html }),
  })
  if (!res.ok) throw new Error(`Resend error: ${await res.text()}`)
}

function gallerySharedEmail({ client_name, project_name, share_link, share_pin }: any) {
  return `
    <div style="font-family:sans-serif;max-width:480px;margin:0 auto;padding:32px">
      <h2 style="color:#0F6E56">Your photos are ready! 📸</h2>
      <p>Hi ${client_name},</p>
      <p>Your photos from <strong>${project_name}</strong> are ready to view and select.</p>
      <div style="background:#E8F5F1;border-radius:12px;padding:20px;margin:24px 0">
        <p style="margin:0 0 8px"><strong>PIN:</strong> <span style="font-size:24px;letter-spacing:4px;color:#0F6E56">${share_pin}</span></p>
        <p style="margin:0;font-size:13px;color:#6B6B6B">You'll need this PIN to access your gallery</p>
      </div>
      <a href="https://yourdomain.com/gallery/${share_link}"
        style="display:block;background:#0F6E56;color:white;text-align:center;padding:14px 24px;border-radius:12px;text-decoration:none;font-weight:600;font-size:16px">
        View My Photos →
      </a>
      <p style="margin-top:24px;font-size:12px;color:#9E9E9E">This link is valid for 6 months.</p>
    </div>
  `
}

function selectionCompleteEmail({ client_name, project_name, selected_count, important_count }: any) {
  return `
    <div style="font-family:sans-serif;max-width:480px;margin:0 auto;padding:32px">
      <h2 style="color:#0F6E56">Selection complete ✅</h2>
      <p><strong>${client_name}</strong> has finished selecting photos for <strong>${project_name}</strong>.</p>
      <div style="background:#E8F5F1;border-radius:12px;padding:20px;margin:24px 0">
        <p style="margin:0 0 8px">📷 <strong>${selected_count}</strong> photos selected</p>
        <p style="margin:0">⭐ <strong>${important_count}</strong> marked as important</p>
      </div>
      <p>Log in to PhotoStudio to download their selections and begin editing.</p>
    </div>
  `
}

// Helper: send FCM push via Supabase (uses service role to look up token)
async function sendFCMPush(
  recipientUserId: string,
  title: string,
  body: string,
  data: Record<string, string> = {}
) {
  const FCM_SERVER_KEY = Deno.env.get("FCM_SERVER_KEY")
  if (!FCM_SERVER_KEY) return // Skip if not configured

  // Fetch FCM token for this user from DB
  const { createClient } = await import("https://esm.sh/@supabase/supabase-js@2")
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )
  const { data: row } = await admin
    .from("photographers")
    .select("fcm_token")
    .eq("id", recipientUserId)
    .single()

  if (!row?.fcm_token) return

  await fetch("https://fcm.googleapis.com/fcm/send", {
    method: "POST",
    headers: {
      "Authorization": `key=${FCM_SERVER_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      to: row.fcm_token,
      notification: { title, body },
      data,
    }),
  })
}
