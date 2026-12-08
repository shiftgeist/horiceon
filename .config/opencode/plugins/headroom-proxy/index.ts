/// <reference path="../../node_modules/@types/node/index.d.ts" />

import { Plugin } from '@opencode/plugin'
import { Console } from 'node:console'
import { createWriteStream } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'

const proxy = new URL('http://127.0.0.1:8787')
const toolSearchNames = new Set(['tool_search_tool_regex', 'tool_search_tool_bm25'])

// ~/.local/share/opencode/log/headroom-proxy.log
const logDirectory = join(process.env.XDG_DATA_HOME ?? join(homedir(), '.local', 'share'),
  'opencode', 'log')
const logPath = join(logDirectory, 'headroom-proxy.log')

export default Plugin.define({
  id: 'headroom-proxy',
  async setup(ctx) {
    const logFile = createWriteStream(logPath, { flags: 'a' })
    const logger = new Console({ stdout: logFile, stderr: logFile })

    logger.log('setup', { proxy: proxy.origin })

    for (const kind of ['context', 'compaction', 'generate', 'title'] as const) {
      await ctx.session.hook(kind, (event) => {
        event.messages = event.messages.flatMap((message) => {
          const content = message.content.filter((part) =>
            !((part.type === 'tool-call' || part.type === 'tool-result')
              && part.providerExecuted && toolSearchNames.has(part.name))
          )
          if (content.length === message.content.length) return [message]
          return content.length ? [{ ...message, content }] : []
        })
      })
    }

    // For debugging
    // await ctx.session.hook("model.request", (event) => {
    //   logger.log("model.request", {
    //     sessionID: event.sessionID,
    //     modelID: event.model.id,
    //     kind: event.kind,
    //   })
    // })

    await ctx.session.hook('http.request', async (event) => {
      let request = event.request
      const upstream = new URL(request.url)
      const originalPath = upstream.pathname
      const route = originalPath.match(/\/(messages|chat\/completions|responses)\/?$/)?.[1]
      if (!route) {
        logger.log('http.request not matching', {
          sessionID: event.sessionID,
          modelID: event.model.id,
          kind: event.kind,
          path: originalPath,
          routed: Boolean(route)
        })
        return
      }
      const isMistralChat = upstream.hostname === 'api.mistral.ai' && route === 'chat/completions'

      if (route === 'messages') {
        const body = await request.clone().json()
        const tools = body.tools as { type?: string; name?: string; defer_loading?: boolean }[]
          | undefined
        const isToolSearch = (tool: NonNullable<typeof tools>[number]) =>
          (tool.name !== undefined && toolSearchNames.has(tool.name))
          || /^tool_search_tool_(regex|bm25)(?:_|$)/.test(tool.type ?? '')

        if (tools?.some(isToolSearch)) {
          const searchTools = tools.filter(isToolSearch)
          body.tools = tools.filter((tool) => !isToolSearch(tool))
          for (const tool of body.tools as NonNullable<typeof tools>) delete tool.defer_loading
          if (body.tools.length === 0
            || searchTools.some((tool) => tool.name === body.tool_choice?.name))
          {
            delete body.tool_choice
          }
          request = new Request(request, { body: JSON.stringify(body) })
          request.headers.delete('content-length')
        }
      }

      if (isMistralChat) {
        const body = await request.clone().json()

        const thinkingChunks = (body.messages ?? [])
          .flatMap((message: any) => (Array.isArray(message.content) ? message.content : []))
          .filter((chunk: any) => chunk?.type === 'thinking' && Array.isArray(chunk.thinking))

        for (const chunk of thinkingChunks) {
          chunk.text = chunk.thinking
            .map((
              item: any
            ) => (typeof item === 'string' ? item : item?.text ?? JSON.stringify(item)))
            .join('\n')
          chunk.type = 'text'
          delete chunk.thinking
          delete chunk.signature
          delete chunk.closed
        }

        if (thinkingChunks.length > 0) {
          request = new Request(request, { body: JSON.stringify(body) })
          request.headers.delete('content-length')
          logger.log('http.request thinking normalized', {
            sessionID: event.sessionID,
            modelID: event.model.id,
            normalizedBlocks: thinkingChunks.length
          })
        }
      }
      const url = new URL(`/v1/${route}${upstream.search}`, proxy)
      const routed = new Request(url, request)
      routed.headers.set('x-headroom-base-url', upstream.origin)
      routed.headers.set('x-headroom-original-path', originalPath)
      routed.headers.set('x-headroom-session-id', event.sessionID)
      routed.headers.delete('host')
      event.request = routed
    })

    // For debugging
    // await ctx.session.hook("http.response", (event) => {
    //   logger.log("http.response", {
    //     sessionID: event.sessionID,
    //     modelID: event.model.id,
    //     kind: event.kind,
    //     status: event.response.status,
    //   })
    // })

    return () => {
      logFile.end()
    }
  }
})
