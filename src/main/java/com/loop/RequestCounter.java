package com.loop;

import java.util.concurrent.atomic.AtomicInteger;

/**
 * 请求计数器，提供线程安全的计数功能。
 * <p>
 * 基于 {@link AtomicInteger} 实现，保证多线程环境下 increment、getCount、reset
 * 等操作的原子性与内存可见性。
 * </p>
 */
public class RequestCounter {

    private final AtomicInteger count;

    /**
     * 创建一个初始计数值为 0 的请求计数器。
     */
    public RequestCounter() {
        this.count = new AtomicInteger(0);
    }

    /**
     * 计数器自增 1。
     *
     * @return 自增后的当前计数值
     */
    public int increment() {
        return count.incrementAndGet();
    }

    /**
     * 获取当前计数值。
     *
     * @return 当前计数值
     */
    public int getCount() {
        return count.get();
    }

    /**
     * 重置计数器为 0。
     */
    public void reset() {
        count.set(0);
    }
}
