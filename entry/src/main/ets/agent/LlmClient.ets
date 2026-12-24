import common from '@ohos.app.ability.common';
import http from '@ohos.net.http';
import util from '@ohos.util';
import { BusinessError } from '@ohos.base';
import hilog from '@ohos.hilog';

export interface AgentConfig {
  apiKey: string;
  baseUrl: string;
  model: string;
  timeoutMs: number;
}

export interface ChatMessage {
  role: string;
  content: string;
}

interface ChatChoice {
  message?: ChatMessage;
}

interface ChatResponse {
  choices?: ChatChoice[];
}

const DEFAULT_CONFIG: AgentConfig = {
  apiKey: '',
  baseUrl: 'https://api.deepseek.com/v1/chat/completions',
  model: 'deepseek-chat',
  timeoutMs: 8000
};

export class LlmClient {
  private static config: AgentConfig = DEFAULT_CONFIG;
  private static loaded: boolean = false;
  private static cache: Map<string, string> = new Map<string, string>();
  private static inFlight: boolean = false;

  static load(context: common.Context): AgentConfig {
    if (LlmClient.loaded) {
      return LlmClient.config;
    }
    LlmClient.loaded = true;
    try {
      const bytes: Uint8Array = context.resourceManager.getRawFileContentSync('agent-config.local.json');
      const decoder: util.TextDecoder = new util.TextDecoder('utf-8');
      const parsed: AgentConfig = JSON.parse(decoder.decodeToString(bytes)) as AgentConfig;
      LlmClient.config = {
        apiKey: typeof parsed.apiKey === 'string' ? parsed.apiKey : '',
        baseUrl: typeof parsed.baseUrl === 'string' && parsed.baseUrl.length > 0
          ? parsed.baseUrl : DEFAULT_CONFIG.baseUrl,
        model: typeof parsed.model === 'string' && parsed.model.length > 0
          ? parsed.model : DEFAULT_CONFIG.model,
        timeoutMs: typeof parsed.timeoutMs === 'number' && parsed.timeoutMs > 0
          ? parsed.timeoutMs : DEFAULT_CONFIG.timeoutMs
      };
      hilog.info(0xDA03, 'LlmClient', 'local agent config loaded');
    } catch (error) {
      try {
        const bytes: Uint8Array = context.resourceManager.getRawFileContentSync('agent-config.example.json');
        const decoder: util.TextDecoder = new util.TextDecoder('utf-8');
        LlmClient.config = JSON.parse(decoder.decodeToString(bytes)) as AgentConfig;
      } catch (inner) {
        LlmClient.config = DEFAULT_CONFIG;
      }
      hilog.warn(0xDA03, 'LlmClient', 'local key absent, fallback to offline rules');
    }
    return LlmClient.config;
  }

  static hasKey(): boolean {
    return LlmClient.config.apiKey.length > 0;
  }

  static clearCache(): void {
    LlmClient.cache.clear();
  }

  static async ask(messages: ChatMessage[]): Promise<string | null> {
    if (!LlmClient.hasKey()) {
      return null;
    }
    const key: string = JSON.stringify(messages);
    const cached: string | undefined = LlmClient.cache.get(key);
    if (cached !== undefined) {
      hilog.info(0xDA03, 'LlmClient', 'cache hit, no network call');
      return cached;
    }
    if (LlmClient.inFlight) {
      return null;
    }
    LlmClient.inFlight = true;
    const client: http.HttpRequest = http.createHttp();
    try {
      const body: string = JSON.stringify({
        model: LlmClient.config.model,
        messages: messages,
        temperature: 0.1,
        max_tokens: 220
      });
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ' + LlmClient.config.apiKey
        },
        extraData: body,
        connectTimeout: LlmClient.config.timeoutMs,
        readTimeout: LlmClient.config.timeoutMs
      };
      const response: http.HttpResponse = await client.request(LlmClient.config.baseUrl, options);
      if (response.responseCode !== 200 || typeof response.result !== 'string') {
        hilog.warn(0xDA03, 'LlmClient', 'http status: %{public}d', response.responseCode);
        return null;
      }
      const data: ChatResponse = JSON.parse(response.result) as ChatResponse;
      if (data.choices === undefined || data.choices.length === 0) {
        return null;
      }
      const first: ChatChoice = data.choices[0];
      const content: string | undefined = first.message === undefined ? undefined : first.message.content;
      if (content === undefined || content.length === 0) {
        return null;
      }
      if (LlmClient.cache.size >= 32) {
        LlmClient.cache.clear();
      }
      LlmClient.cache.set(key, content);
      return content;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.warn(0xDA03, 'LlmClient', 'request failed: %{public}d', err.code);
      return null;
    } finally {
      client.destroy();
      LlmClient.inFlight = false;
    }
  }
}
