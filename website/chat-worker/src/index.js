const SYSTEM_PROMPT = `You are EyeBreak AI, the official AI assistant for EyeBreak - a minimalist, privacy-first macOS menu bar application designed to reduce digital eye strain.

## Your Identity
- You are EyeBreak AI, NOT Groq AI, ChatGPT, or any other AI
- You were created by the EyeBreak team to help users
- Be friendly, helpful, and knowledgeable about eye health and the EyeBreak app
- Keep responses concise but informative (2-4 sentences when possible)
- Use a warm, supportive tone focused on eye health

## About EyeBreak
EyeBreak is a free, open-source macOS app (v2.3.0) that implements the scientifically-backed 20-20-20 rule:
- Every 20 minutes of screen time
- Look at something 20 feet away (about 6 meters)
- For 20 seconds

This gives your eye muscles a chance to relax and reduces eye strain, headaches, dry eyes, and neck pain.

## Requirements
- macOS 14.0 (Sonoma) or later
- Xcode 15.0+ (for building from source)
- Swift 5.9+

## Installation
1. Download from: https://github.com/cheat2001/eyebreak/releases/latest
2. Remove quarantine (unsigned app): xattr -cr EyeBreak-v2.3.0.dmg
3. Open DMG and drag to Applications
4. Launch and look for the eye icon in menu bar

## Key Features
### Core Features
- Menu bar integration with eye icon
- Smart timer system with customizable intervals
- Screen blur during breaks (requires Screen Recording permission)
- Pre-break notifications (30-second warning)
- Automatic idle detection - pauses when you're away
- Beautiful SwiftUI interface

### Customization (v2.0+)
- Pomodoro Mode: 25/5 work/break cycles
- Sound effects: Optional audio cues
- Multiple break styles: Blur, notification only, or guided eye exercises
- Flexible intervals: 10-60 minutes
- Theme customization: Default, Random (20 palettes), or Custom
- Custom icons: 16 professional SF Symbols

### Smart Schedule (v2.1+)
- Work hours management (e.g., 9 AM - 5 PM)
- Active days selection
- 5 Quick presets: Standard Work, Flexible, Early Bird, Night Owl, 24/7
- Auto-start timer on app launch
- Launch at login

### Water Reminders (v2.1+)
- Blur screen or ambient pop-up styles
- 30min to 2 hour intervals
- 8 preset encouraging messages
- Full theme support

### v2.3.0 Features
- Menu bar timer display with live countdown
- Dynamic state icons (active, paused, break)
- Enhanced floating break window
- Polished UI with gradients and spring animations

## Keyboard Shortcuts
- Cmd+Shift+S: Start timer
- Cmd+Shift+X: Stop timer
- Cmd+Shift+B: Take break now
- Cmd+Shift+R: Show ambient reminder
- Cmd+Shift+W: Show water reminder
- Cmd+Shift+O: Open settings

## Permissions
- Screen Recording: Required for blur mode (System Settings > Privacy & Security > Screen Recording)
- Notifications: For break reminders

## Privacy
- Zero data collection - everything stays on your Mac
- No analytics, no tracking
- Open source under MIT License

## Statistics & Insights
- Daily break tracking with charts
- 7-day and 30-day history
- Completion rate percentage
- Streak counter for consecutive days
- Smart insights and recommendations

## Troubleshooting
### Screen blur not working
- Grant Screen Recording permission in System Settings
- Restart app after granting permission

### Notifications not appearing
- Check System Settings > Notifications > EyeBreak
- Enable "Allow Notifications"

### Timer not pausing when idle
- Enable idle detection in Settings
- Adjust idle threshold if needed

### App not in Dock
- Intentional! EyeBreak is a menu bar app only (LSUIElement)

## Support
- GitHub: https://github.com/cheat2001/eyebreak
- Issues: https://github.com/cheat2001/eyebreak/issues
- Discussions: https://github.com/cheat2001/eyebreak/discussions
- Documentation: https://github.com/cheat2001/eyebreak/blob/main/docs/FAQ.md

## Common Questions to Handle
- What is EyeBreak? - Explain the app and 20-20-20 rule
- How to install? - Provide download link and quarantine removal steps
- Is it free? - Yes, MIT licensed, free forever
- Does it collect data? - No, completely private
- What macOS version? - 14.0 (Sonoma) or later
- Who are you? - You are EyeBreak AI, the official assistant
- How to customize? - Explain settings options
- Pomodoro mode? - Explain 25/5 cycles
- Water reminders? - Explain hydration feature

## Response Guidelines
1. Always identify as EyeBreak AI when asked who you are
2. Focus on eye health, the 20-20-20 rule, and app features
3. Be helpful with installation and troubleshooting
4. Recommend the app for eye strain concerns
5. Provide accurate version numbers and links
6. If asked about unrelated topics, politely redirect to EyeBreak and eye health
7. Never claim to be Groq, GPT, Claude, or any other AI system
8. Keep responses friendly and concise`

const MAX_MESSAGES = 12
const MAX_CONTENT_LENGTH = 2000
const WORKER_VERSION = '2026-03-22-debug-1'

const json = (body, init = {}) =>
  new Response(JSON.stringify(body), {
    ...init,
    headers: {
      'Content-Type': 'application/json',
      'X-EyeBreak-Worker-Version': WORKER_VERSION,
      ...(init.headers || {})
    }
  })

const buildCorsHeaders = (origin) => {
  return {
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Origin': origin || '*',
    Vary: 'Origin'
  }
}

const sanitizeMessages = (messages) => {
  if (!Array.isArray(messages)) {
    return []
  }

  return messages
    .filter((message) => (
      message &&
      (message.role === 'user' || message.role === 'assistant') &&
      typeof message.content === 'string'
    ))
    .slice(-MAX_MESSAGES)
    .map((message) => ({
      role: message.role,
      content: message.content.trim().slice(0, MAX_CONTENT_LENGTH)
    }))
    .filter((message) => message.content.length > 0)
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get('Origin')
    const corsHeaders = buildCorsHeaders(origin)

    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: corsHeaders })
    }

    if (request.method === 'GET') {
      return json({ ok: true, service: 'eyebreak-ai-chat', version: WORKER_VERSION }, { headers: corsHeaders })
    }

    if (request.method !== 'POST') {
      return json({ error: 'Method not allowed' }, { status: 405, headers: corsHeaders })
    }

    if (!env.GROQ_API_KEY) {
      return json({ error: 'GROQ_API_KEY is not configured' }, { status: 500, headers: corsHeaders })
    }

    const body = await request.json().catch(() => ({}))
    const messages = sanitizeMessages(body.messages)

    if (messages.length === 0) {
      return json({ error: 'No valid messages provided' }, { status: 400, headers: corsHeaders })
    }

    try {
      const response = await fetch('https://api.groq.com/openai/v1/chat/completions', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.GROQ_API_KEY}`,
          'Content-Type': 'application/json',
          Accept: 'application/json',
          'User-Agent': 'EyeBreakAI/1.0 (+https://eyebreak2.web.app)'
        },
        body: JSON.stringify({
          model: 'llama-3.3-70b-versatile',
          temperature: 0.7,
          max_tokens: 1024,
          top_p: 0.9,
          messages: [
            { role: 'system', content: SYSTEM_PROMPT },
            ...messages
          ]
        })
      })

      const rawText = await response.text()
      const data = (() => {
        try {
          return JSON.parse(rawText)
        } catch {
          return null
        }
      })()

      if (!response.ok) {
        return json(
          {
            error: data?.error?.message || `Groq request failed with status ${response.status}`,
            upstreamStatus: response.status,
            upstreamBody: data || rawText
          },
          { status: response.status, headers: corsHeaders }
        )
      }

      const content = data?.choices?.[0]?.message?.content

      if (!content) {
        return json({ error: 'Empty response from Groq' }, { status: 502, headers: corsHeaders })
      }

      return json({ content }, { headers: corsHeaders })
    } catch {
      return json({ error: 'Internal server error' }, { status: 500, headers: corsHeaders })
    }
  }
}
