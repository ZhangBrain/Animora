// LLM Client
// Handles communication with LLM providers (MiniMax Token Plan / Claude compatible)

import { ChatAnthropic } from '@langchain/anthropic';
import { HumanMessage } from '@langchain/core/messages';

export interface LLMConfig {
  apiKey: string;
  model?: string;
  baseURL?: string;
  maxTokens?: number;
  temperature?: number;
}

// MiniMax Token Plan defaults
const MINIMAX_DEFAULTS = {
  baseURL: 'https://api.minimaxi.com/anthropic',
  model: 'MiniMax-M2.7',
  maxTokens: 4096,
};

export class LLMClient {
  private client: ChatAnthropic | null = null;
  private config: LLMConfig | null = null;

  configure(config: LLMConfig): void {
    this.config = config;

    const isMiniMax = config.apiKey.startsWith('sk-cp-');
    const baseURL = config.baseURL || (isMiniMax ? MINIMAX_DEFAULTS.baseURL : undefined);
    const model = config.model || (isMiniMax ? MINIMAX_DEFAULTS.model : 'claude-sonnet-4-20250514');
    const maxTokens = config.maxTokens || (isMiniMax ? MINIMAX_DEFAULTS.maxTokens : 4096);

    // IMPORTANT: LangChain uses `anthropicApiUrl` not `baseURL`
    const clientConfig: any = {
      apiKey: config.apiKey,
      model,
      maxTokens,
      temperature: config.temperature ?? 0.7,
    };

    if (baseURL) {
      clientConfig.anthropicApiUrl = baseURL;
    }

    this.client = new ChatAnthropic(clientConfig);

    console.log('[LLMClient] Configured:');
    console.log(`  - Provider: ${isMiniMax ? 'MiniMax Token Plan' : 'Anthropic'}`);
    console.log(`  - Model: ${model}`);
    if (baseURL) {
      console.log(`  - Base URL: ${baseURL}`);
    }
  }

  isConfigured(): boolean {
    return this.client !== null && this.config !== null;
  }

  /**
   * Auto-configure from environment variables
   * Supports: MINIMAX_API_KEY, ANTHROPIC_API_KEY
   * Also reads ANTHROPIC_BASE_URL as fallback for baseURL
   */
  configureFromEnv(): boolean {
    const minimaxKey = process.env.MINIMAX_API_KEY;
    const anthropicKey = process.env.ANTHROPIC_API_KEY;
    const baseURL = process.env.MINIMAX_BASE_URL || process.env.ANTHROPIC_BASE_URL;

    if (minimaxKey) {
      this.configure({
        apiKey: minimaxKey,
        model: process.env.MINIMAX_MODEL,
        baseURL,
      });
      return true;
    }

    if (anthropicKey) {
      this.configure({
        apiKey: anthropicKey,
        model: process.env.ANTHROPIC_MODEL,
        baseURL,
      });
      return true;
    }

    return false;
  }

  async complete(prompt: string): Promise<string> {
    if (!this.client) {
      throw new Error('LLM client not configured. Call configure() first.');
    }

    const DEBUG = process.env.DEBUG_LLM === 'true';

    console.log('[LLMClient] Sending request to LLM...');
    if (DEBUG) {
      console.log('[LLMClient] --- PROMPT START ---');
      console.log(prompt);
      console.log('[LLMClient] --- PROMPT END ---');
      console.log(`[LLMClient] Prompt length: ${prompt.length} chars`);
    }

    const startTime = Date.now();

    try {
      const response = await this.client.invoke([
        new HumanMessage(prompt),
      ]);

      const duration = Date.now() - startTime;
      console.log(`[LLMClient] Received response in ${duration}ms`);

      if (DEBUG) {
        console.log('[LLMClient] --- RAW RESPONSE ---');
        console.log(JSON.stringify(response, null, 2));
        console.log('[LLMClient] --- END RAW RESPONSE ---');
      }

      // Handle different response formats
      const content = response.content;
      if (typeof content === 'string') {
        return content;
      }

      // Handle array format (MiniMax M2.7 with thinking mode)
      if (Array.isArray(content)) {
        // Extract text blocks
        const textParts: string[] = [];
        for (const block of content as unknown[]) {
          if (block && typeof block === 'object' && 'text' in block) {
            const text = (block as { text: unknown }).text;
            if (typeof text === 'string') {
              textParts.push(text);
            }
          }
        }
        if (textParts.length > 0) {
          return textParts.join('\n');
        }
      }

      // Fallback
      return String(content);
    } catch (error) {
      console.error('[LLMClient] LLM call failed:', error);
      if (DEBUG) {
        console.error('[LLMClient] --- ERROR DETAILS ---');
        console.error(JSON.stringify(error, null, 2));
      }
      throw error;
    }
  }

  async completeJson<T = unknown>(prompt: string): Promise<T> {
    const response = await this.complete(prompt);

    // Try to extract JSON from response
    const jsonMatch = response.match(/```json\n([\s\S]*?)\n```|(\{[\s\S]*\})/);
    const jsonStr = jsonMatch
      ? (jsonMatch[1] || jsonMatch[2])
      : response;

    try {
      return JSON.parse(jsonStr) as T;
    } catch {
      throw new Error(`Failed to parse JSON from LLM response: ${jsonStr.substring(0, 200)}...`);
    }
  }
}

// Singleton instance
export const llmClient = new LLMClient();
