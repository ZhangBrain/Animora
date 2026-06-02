// LLM Test Script with debug info
// Test LLM connection directly without Studio

import 'dotenv/config';
import { llmClient } from '../src/llm/llm_client';
import { buildToolCallingPrompt } from '../src/prompts/tool_calling_prompt';

async function testLLM() {
  console.log('=== Animora Agent Service - LLM Test ===\n');

  // Debug: show env loading status
  console.log('--- Environment Debug ---');
  console.log('MINIMAX_API_KEY loaded:', !!process.env.MINIMAX_API_KEY);
  console.log('MINIMAX_API_KEY prefix:', process.env.MINIMAX_API_KEY?.substring(0, 10));
  console.log('MINIMAX_MODEL:', process.env.MINIMAX_MODEL || '(not set, using default)');
  console.log('MINIMAX_BASE_URL:', process.env.MINIMAX_BASE_URL || '(not set)');
  console.log('ANTHROPIC_API_KEY loaded:', !!process.env.ANTHROPIC_API_KEY);
  console.log('');

  // Auto-configure from environment
  if (!llmClient.configureFromEnv()) {
    console.error('❌ No API key found');
    console.log('\nSet one of these environment variables:');
    console.log('  export MINIMAX_API_KEY=sk-cp-...     # MiniMax Token Plan (Recommended)');
    console.log('  export ANTHROPIC_API_KEY=sk-ant-...  # Anthropic Claude');
    process.exit(1);
  }

  console.log('✓ LLM configured\n');

  // Test prompt
  const prompt = '做一个10秒产品介绍动画，展示一个AI报表工具，Logo从上面掉下来，在中间弹跳几下';

  const project = {
    aspectRatio: '9:16',
    duration: 10,
    style: 'tech',
  };

  const assets = [
    {
      id: 'asset_logo',
      type: 'image',
      name: 'logo.png',
      description: '公司Logo',
    },
  ];

  const capabilities = {
    actions: [
      'fadeIn', 'fadeOut', 'moveTo', 'scaleTo', 'rotateTo',
      'slideIn', 'slideOut', 'typewriter', 'bounce', 'cameraZoom',
    ],
    maxScenes: 3,
    maxObjectsPerScene: 6,
  };

  console.log('Calling LLM...');
  console.log('(This may take up to 60 seconds)\n');

  try {
    const fullPrompt = buildToolCallingPrompt(prompt, project, assets, capabilities);
    const response = await llmClient.complete(fullPrompt);

    console.log('\n=== LLM Response (first 1000 chars) ===\n');
    console.log(response.substring(0, 10000));
    console.log('\n...\n');

    // Try to parse as JSON
    console.log('=== Parsed JSON ===\n');
    const jsonMatch = response.match(/```json\n([\s\S]*?)\n```|(\{[\s\S]*\})/);
    if (jsonMatch) {
      const jsonStr = jsonMatch[1] || jsonMatch[2];
      try {
        const parsed = JSON.parse(jsonStr);
        console.log(JSON.stringify(parsed, null, 2).substring(0, 5000));
        console.log('\n✅ JSON parsed successfully!');
      } catch (e) {
        console.log('❌ Failed to parse JSON:', (e as Error).message);
      }
    } else {
      console.log('(Could not extract JSON from response)');
    }

    console.log('\n✅ LLM Test completed!');
  } catch (error: any) {
    console.error('\n❌ LLM Test failed');
    console.error('Error message:', error.message);

    if (error.status) {
      console.error('Status:', error.status);
    }
    if (error.error) {
      console.error('API error:', JSON.stringify(error.error, null, 2));
    }
    if (error.headers) {
      console.error('Headers:', Object.fromEntries(error.headers.entries?.() || []));
    }

    console.log('\n--- Troubleshooting ---');
    console.log('1. Check your API key is valid');
    console.log('2. Check the model name is correct (try MiniMax-M2.7 without -highspeed)');
    console.log('3. Check your network connection');
    console.log('4. Try the curl test:');
    console.log('   curl -X POST "https://api.minimaxi.com/anthropic/v1/messages" \\');
    console.log('     -H "Content-Type: application/json" \\');
    console.log('     -H "x-api-key: $MINIMAX_API_KEY" \\');
    console.log('     -H "anthropic-version: 2023-06-01" \\');
    console.log('     -d \'{"model": "MiniMax-M2.7", "max_tokens": 50, "messages": [{"role": "user", "content": "hi"}]}\'');

    process.exit(1);
  }
}

testLLM();
