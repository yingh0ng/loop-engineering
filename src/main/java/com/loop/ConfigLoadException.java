package com.loop;

/**
 * 配置加载异常。当配置文件读取失败或配置值格式错误时抛出。
 */
public class ConfigLoadException extends RuntimeException {

    public ConfigLoadException(String message) {
        super(message);
    }

    public ConfigLoadException(String message, Throwable cause) {
        super(message, cause);
    }
}
