package com.loop;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Properties;

/**
 * 配置加载器，支持从 properties 文件读取 key=value 格式的配置。
 * 提供自定义默认值能力，当配置项缺失时返回默认值而非抛出异常。
 */
public class ConfigLoader {

    private final Properties properties;

    /**
     * 从指定文件路径加载配置。
     *
     * @param filePath 配置文件路径
     * @throws IllegalArgumentException 如果文件路径为 null 或空
     * @throws ConfigLoadException      如果文件不存在或读取失败
     */
    public ConfigLoader(String filePath) {
        this(filePath, false);
    }

    /**
     * 从指定文件路径加载配置，支持可选模式。
     *
     * @param filePath 配置文件路径
     * @param optional 是否可选。为 true 时文件不存在则返回空配置而非抛异常
     * @throws IllegalArgumentException 如果文件路径为 null 或空
     * @throws ConfigLoadException      如果文件不存在或读取失败（且 optional 为 false）
     */
    public ConfigLoader(String filePath, boolean optional) {
        if (filePath == null || filePath.trim().isEmpty()) {
            throw new IllegalArgumentException("配置文件路径不能为 null 或空");
        }
        this.properties = new Properties();
        loadFromFile(filePath, optional);
    }

    /**
     * 从 InputStream 加载配置（主要用于测试或非文件来源）。
     */
    ConfigLoader(InputStream inputStream) {
        this.properties = new Properties();
        try {
            properties.load(inputStream);
        } catch (IOException e) {
            throw new ConfigLoadException("从输入流读取配置失败", e);
        }
    }

    private void loadFromFile(String filePath, boolean optional) {
        Path path = Paths.get(filePath);
        if (!Files.exists(path)) {
            if (optional) {
                return;
            }
            throw new ConfigLoadException("配置文件不存在: " + filePath);
        }
        try (InputStream input = Files.newInputStream(path)) {
            properties.load(input);
        } catch (IOException e) {
            throw new ConfigLoadException("读取配置文件失败: " + filePath, e);
        }
    }

    /**
     * 获取字符串配置值。
     *
     * @param key 配置键
     * @return 配置值，不存在时返回 null
     */
    public String getString(String key) {
        return properties.getProperty(key);
    }

    /**
     * 获取字符串配置值，带默认值。
     *
     * @param key          配置键
     * @param defaultValue 默认值
     * @return 配置值，不存在时返回 defaultValue
     */
    public String getString(String key, String defaultValue) {
        return properties.getProperty(key, defaultValue);
    }

    /**
     * 获取整数配置值。
     *
     * @param key 配置键
     * @return 配置值，不存在时返回 null
     * @throws ConfigLoadException 如果配置值不是有效的整数
     */
    public Integer getInt(String key) {
        String value = properties.getProperty(key);
        if (value == null) {
            return null;
        }
        try {
            return Integer.parseInt(value.trim());
        } catch (NumberFormatException e) {
            throw new ConfigLoadException("配置项 '" + key + "' 的值不是有效的整数: " + value);
        }
    }

    /**
     * 获取整数配置值，带默认值。
     *
     * @param key          配置键
     * @param defaultValue 默认值
     * @return 配置值，不存在时返回 defaultValue
     * @throws ConfigLoadException 如果配置值不是有效的整数
     */
    public int getInt(String key, int defaultValue) {
        Integer value = getInt(key);
        return value != null ? value : defaultValue;
    }

    /**
     * 获取布尔配置值。
     * 支持 true/false、yes/no、on/off（不区分大小写）。
     *
     * @param key 配置键
     * @return 配置值，不存在时返回 null
     * @throws ConfigLoadException 如果配置值不是有效的布尔值
     */
    public Boolean getBoolean(String key) {
        String value = properties.getProperty(key);
        if (value == null) {
            return null;
        }
        String trimmed = value.trim().toLowerCase();
        if ("true".equals(trimmed) || "yes".equals(trimmed) || "on".equals(trimmed)) {
            return Boolean.TRUE;
        }
        if ("false".equals(trimmed) || "no".equals(trimmed) || "off".equals(trimmed)) {
            return Boolean.FALSE;
        }
        throw new ConfigLoadException("配置项 '" + key + "' 的值不是有效的布尔值: " + value);
    }

    /**
     * 获取布尔配置值，带默认值。
     *
     * @param key          配置键
     * @param defaultValue 默认值
     * @return 配置值，不存在时返回 defaultValue
     * @throws ConfigLoadException 如果配置值不是有效的布尔值
     */
    public boolean getBoolean(String key, boolean defaultValue) {
        Boolean value = getBoolean(key);
        return value != null ? value : defaultValue;
    }

    /**
     * 判断配置项是否存在。
     *
     * @param key 配置键
     * @return 存在返回 true，否则返回 false
     */
    public boolean containsKey(String key) {
        if (key == null) {
            return false;
        }
        return properties.containsKey(key);
    }
}
