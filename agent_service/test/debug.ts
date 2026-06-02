// Quick debug helper

import 'dotenv/config';
import { llmClient } from '../src/llm/llm_client';

async function quickDebug() {
  console.log('=== Quick Debug ===\n');

  if (!llmClient.configureFromEnv()) {
    console.error('No API key found');
    return;
  }

  // Test 1: Simple greeting
  console.log('Test 1: Simple greeting');
  try {
    const r1 = await llmClient.complete('Say "hello" in one word');
    console.log('  Response:', r1);
  } catch (e: any) {
    console.error('  Failed:', e.message);
  }

  // Test 2: JSON output
  console.log('\nTest 2: JSON output');
  try {
    const r2 = await llmClient.complete('Output valid JSON: {"a": 1, "b": 2}');
    console.log('  Response:', r2);
  } catch (e: any) {
    console.error('  Failed:', e.message);
  }

  // Test 3: Custom debug with timing
  console.log('\nTest 3: Timing test');
  const start = Date.now();
  try {
    const r3 = await llmClient.complete('Count from 1 to 5');
    console.log(`  Response: ${r3} (${Date.now() - start}ms)`);
  } catch (e: any) {
    console.error(`  Failed after ${Date.now() - start}ms:`, e.message);
  }
}

quickDebug();
