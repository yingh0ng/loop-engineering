package com.loop;

import org.junit.Test;

import static org.junit.Assert.*;

/**
 * RequestCounter 的单元测试。
 * <p>
 * 覆盖正常计数、多线程并发安全、重置等场景。
 * </p>
 */
public class RequestCounterTest {

    // ========== 基础计数功能 ==========

    @Test
    public void testNewCounter_shouldStartAtZero() {
        RequestCounter counter = new RequestCounter();
        assertEquals("新计数器初始值应为 0", 0, counter.getCount());
    }

    @Test
    public void testIncrement_shouldIncreaseByOne() {
        RequestCounter counter = new RequestCounter();
        int result = counter.increment();
        assertEquals("increment 应返回自增后的值", 1, result);
        assertEquals("自增后计数值应为 1", 1, counter.getCount());
    }

    @Test
    public void testIncrement_multipleTimes_shouldAccumulate() {
        RequestCounter counter = createCounter(3);
        assertEquals("多次自增后计数值应累加", 3, counter.getCount());
    }

    @Test
    public void testIncrement_shouldReturnUpdatedCountEachTime() {
        RequestCounter counter = new RequestCounter();
        assertEquals("第 1 次自增应返回 1", 1, counter.increment());
        assertEquals("第 2 次自增应返回 2", 2, counter.increment());
        assertEquals("第 3 次自增应返回 3", 3, counter.increment());
    }

    @Test
    public void testGetCount_multipleIncrements() {
        RequestCounter counter = createCounter(5);
        assertEquals("多次自增后 getCount 应返回准确值", 5, counter.getCount());
    }

    // ========== 重置功能 ==========

    @Test
    public void testReset_shouldSetCountToZero() {
        RequestCounter counter = createCounter(10);
        counter.reset();
        assertEquals("重置后计数值应为 0", 0, counter.getCount());
    }

    @Test
    public void testReset_afterResetShouldAllowReCounting() {
        RequestCounter counter = createCounter(5);
        counter.reset();
        int result = counter.increment();
        assertEquals("重置后首次自增应返回 1", 1, result);
        assertEquals("重置后计数值应为 1", 1, counter.getCount());
    }

    @Test
    public void testReset_emptyCounter_shouldRemainZero() {
        RequestCounter counter = new RequestCounter();
        counter.reset();
        assertEquals("空计数器重置后仍为 0", 0, counter.getCount());
    }

    @Test
    public void testReset_multipleResets_shouldWorkCorrectly() {
        RequestCounter counter = createCounter(3);
        counter.reset();
        incrementTimes(counter, 7);
        assertEquals("多次重置+自增后计数值应为 7", 7, counter.getCount());
        counter.reset();
        assertEquals("第二次重置后计数值应为 0", 0, counter.getCount());
    }

    // ========== 空值/边界场景 ==========

    @Test
    public void testNoIncrement_shouldRemainZero() {
        RequestCounter counter = new RequestCounter();
        assertEquals("未自增时计数值应为 0", 0, counter.getCount());
    }

    @Test
    public void testIncrementOnce_thenGetCount_shouldBeOne() {
        RequestCounter counter = createCounter(1);
        assertEquals(1, counter.getCount());
        assertEquals(1, counter.getCount());
    }

    // ========== 并发安全测试 ==========

    @Test
    public void testConcurrentIncrements() throws InterruptedException {
        final RequestCounter counter = new RequestCounter();
        int threadCount = 10;
        int incrementsPerThread = 1000;

        Thread[] threads = new Thread[threadCount];
        for (int i = 0; i < threadCount; i++) {
            threads[i] = new Thread(() -> {
                for (int j = 0; j < incrementsPerThread; j++) {
                    counter.increment();
                }
            });
            threads[i].start();
        }

        for (Thread thread : threads) {
            thread.join();
        }

        assertEquals("多线程并发自增后计数值应等于总自增次数",
                threadCount * incrementsPerThread, counter.getCount());
    }

    @Test
    public void testConcurrentIncrementAndReset() throws InterruptedException {
        final RequestCounter counter = new RequestCounter();

        Thread incrementThread = new Thread(() -> {
            for (int i = 0; i < 10000; i++) {
                counter.increment();
            }
        });

        Thread resetThread = new Thread(() -> {
            for (int i = 0; i < 100; i++) {
                counter.reset();
                try {
                    Thread.sleep(1);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
            }
        });

        incrementThread.start();
        resetThread.start();

        incrementThread.join();
        resetThread.join();

        int finalCount = counter.getCount();
        assertTrue("并发自增和重置后计数值应大于等于 0 且不超过 10000",
                finalCount >= 0 && finalCount <= 10000);
    }

    @Test
    public void testConcurrentGetCount() throws InterruptedException {
        final RequestCounter counter = createCounter(500);

        Thread[] readers = new Thread[5];
        for (int i = 0; i < 5; i++) {
            readers[i] = new Thread(() -> {
                for (int j = 0; j < 100; j++) {
                    int count = counter.getCount();
                    assertTrue("getCount 应始终返回非负值", count >= 0);
                }
            });
            readers[i].start();
        }

        for (Thread thread : readers) {
            thread.join();
        }
    }

    // ========== 辅助方法 ==========

    /**
     * 创建一个已自增指定次数的新计数器。
     */
    private static RequestCounter createCounter(int times) {
        RequestCounter counter = new RequestCounter();
        incrementTimes(counter, times);
        return counter;
    }

    /**
     * 在指定计数器上自增指定次数。
     */
    private static void incrementTimes(RequestCounter counter, int times) {
        for (int i = 0; i < times; i++) {
            counter.increment();
        }
    }
}
