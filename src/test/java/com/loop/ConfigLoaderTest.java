package com.loop;

import org.junit.Before;
import org.junit.BeforeClass;
import org.junit.Test;

import java.io.ByteArrayInputStream;
import java.io.File;
import java.io.InputStream;
import java.net.URISyntaxException;
import java.net.URL;
import java.nio.charset.StandardCharsets;

import static org.junit.Assert.*;

/**
 * ConfigLoader 的单元测试。
 */
public class ConfigLoaderTest {

    private static String testConfigPath;

    private ConfigLoader loader;

    @BeforeClass
    public static void setUpClass() throws URISyntaxException {
        URL url = ConfigLoaderTest.class.getClassLoader().getResource("test-config.properties");
        assertNotNull("测试资源文件 test-config.properties 不存在", url);
        testConfigPath = new File(url.toURI()).getAbsolutePath();
    }

    @Before
    public void setUp() {
        loader = new ConfigLoader(testConfigPath);
    }

    // ========== 文件加载测试 ==========

    @Test
    public void testLoadFromExistingFile() {
        assertNotNull("应从存在的文件成功加载配置", loader);
    }

    @Test(expected = ConfigLoadException.class)
    public void testLoadFromNonExistentFile() {
        new ConfigLoader("/nonexistent_dir_xyz_123/config.properties");
    }

    @Test
    public void testOptionalFileNotExists() {
        ConfigLoader optionalLoader = new ConfigLoader(
                "/nonexistent_dir_xyz_123/config.properties", true);
        assertNotNull("可选模式应返回非空实例", optionalLoader);
        assertFalse("可选模式下不存在的文件应包含空配置",
                optionalLoader.containsKey("anything"));
        assertNull("可选模式下不存在的文件应返回 null",
                optionalLoader.getString("anything"));
    }

    @Test(expected = IllegalArgumentException.class)
    public void testLoadWithNullFilePath() {
        new ConfigLoader((String) null);
    }

    @Test(expected = IllegalArgumentException.class)
    public void testLoadWithEmptyFilePath() {
        new ConfigLoader("");
    }

    @Test(expected = IllegalArgumentException.class)
    public void testLoadWithBlankFilePath() {
        new ConfigLoader("   ");
    }

    @Test
    public void testLoadFromInputStream() {
        String content = "custom.key=custom_value\ncustom.num=42";
        InputStream input = new ByteArrayInputStream(
                content.getBytes(StandardCharsets.UTF_8));
        ConfigLoader streamLoader = new ConfigLoader(input);
        assertEquals("应从 InputStream 成功加载配置",
                "custom_value", streamLoader.getString("custom.key"));
        assertEquals("应从 InputStream 加载数字配置",
                42, streamLoader.getInt("custom.num").intValue());
    }

    @Test(expected = IllegalArgumentException.class)
    public void testOptionalNullFilePath() {
        // 即使 optional=true，null 路径也应抛异常
        new ConfigLoader((String) null, true);
    }

    // ========== 字符串配置测试 ==========

    @Test
    public void testGetStringExistingKey() {
        assertEquals("TestApp", loader.getString("app.name"));
    }

    @Test
    public void testGetStringMissingKey() {
        assertNull("不存在的键应返回 null", loader.getString("app.nonexistent"));
    }

    @Test
    public void testGetStringWithDefaultExistingKey() {
        assertEquals("有值时应返回值本身",
                "TestApp", loader.getString("app.name", "DefaultApp"));
    }

    @Test
    public void testGetStringWithDefaultMissingKey() {
        assertEquals("无值时应返回默认值",
                "DefaultApp", loader.getString("app.nonexistent", "DefaultApp"));
    }

    // ========== 整数配置测试 ==========

    @Test
    public void testGetIntExistingKey() {
        assertEquals(Integer.valueOf(100), loader.getInt("app.maxConnections"));
    }

    @Test
    public void testGetIntMissingKey() {
        assertNull("不存在的键应返回 null", loader.getInt("app.nonexistent"));
    }

    @Test
    public void testGetIntWithDefaultExistingKey() {
        assertEquals(100, loader.getInt("app.maxConnections", 50));
    }

    @Test
    public void testGetIntWithDefaultMissingKey() {
        assertEquals(50, loader.getInt("app.nonexistent", 50));
    }

    @Test(expected = ConfigLoadException.class)
    public void testGetIntInvalidFormat() {
        loader.getInt("app.invalidInt");
    }

    // ========== 布尔配置测试 ==========

    @Test
    public void testGetBooleanTrue() {
        assertEquals(Boolean.TRUE, loader.getBoolean("app.debug"));
    }

    @Test
    public void testGetBooleanYesValue() {
        assertEquals(Boolean.TRUE, loader.getBoolean("app.featureEnabled"));
    }

    @Test
    public void testGetBooleanOffValue() {
        assertEquals(Boolean.FALSE, loader.getBoolean("app.offlineMode"));
    }

    @Test
    public void testGetBooleanMissingKey() {
        assertNull("不存在的键应返回 null",
                loader.getBoolean("app.nonexistent"));
    }

    @Test
    public void testGetBooleanWithDefaultExistingKey() {
        assertTrue("有值时返回实际值",
                loader.getBoolean("app.debug", false));
    }

    @Test
    public void testGetBooleanWithDefaultMissingKey() {
        assertTrue("无值时返回默认值",
                loader.getBoolean("app.nonexistent", true));
    }

    @Test(expected = ConfigLoadException.class)
    public void testGetBooleanInvalidFormat() {
        loader.getBoolean("app.invalidBool");
    }

    // ========== 布尔值各种格式测试 ==========

    @Test
    public void testBooleanParsingTrue() {
        assertTrue("true应解析为true",
                parseAndGetBoolean("test.key=true"));
    }

    @Test
    public void testBooleanParsingFalse() {
        assertFalse("false应解析为false",
                parseAndGetBoolean("test.key=false"));
    }

    @Test
    public void testBooleanParsingYes() {
        assertTrue("yes应解析为true",
                parseAndGetBoolean("test.key=yes"));
    }

    @Test
    public void testBooleanParsingNo() {
        assertFalse("no应解析为false",
                parseAndGetBoolean("test.key=no"));
    }

    @Test
    public void testBooleanParsingOn() {
        assertTrue("on应解析为true",
                parseAndGetBoolean("test.key=on"));
    }

    @Test
    public void testBooleanParsingOff() {
        assertFalse("off应解析为false",
                parseAndGetBoolean("test.key=off"));
    }

    @Test
    public void testBooleanParsingCaseInsensitive() {
        assertTrue("大写TRUE应解析为true",
                parseAndGetBoolean("test.key=TRUE"));
        assertFalse("大写FALSE应解析为false",
                parseAndGetBoolean("test.key=FALSE"));
        assertTrue("混合大小写Yes应解析为true",
                parseAndGetBoolean("test.key=Yes"));
        assertFalse("大写OFF应解析为false",
                parseAndGetBoolean("test.key=OFF"));
    }

    // ========== containsKey 测试 ==========

    @Test
    public void testContainsKeyExisting() {
        assertTrue("存在的键应返回 true", loader.containsKey("app.name"));
    }

    @Test
    public void testContainsKeyMissing() {
        assertFalse("不存在的键应返回 false", loader.containsKey("app.nonexistent"));
    }

    @Test
    public void testContainsKeyNull() {
        assertFalse("null 键应返回 false", loader.containsKey(null));
    }

    // ========== 辅助方法 ==========

    /**
     * 从一行 key=value 文本创建 ConfigLoader 并读取布尔值。
     */
    private boolean parseAndGetBoolean(String line) {
        InputStream input = new ByteArrayInputStream(
                line.getBytes(StandardCharsets.UTF_8));
        ConfigLoader cl = new ConfigLoader(input);
        return cl.getBoolean("test.key");
    }
}
