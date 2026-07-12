package com.loop;

import org.junit.Test;

import static org.junit.Assert.*;

/**
 * StringUtils 工具类的单元测试。
 */
public class StringUtilsTest {

    // ========== reverse 方法测试 ==========

    @Test
    public void testReverse_NormalString() {
        assertEquals("cba", StringUtils.reverse("abc"));
    }

    @Test
    public void testReverse_WithSpaces() {
        assertEquals("olleh dlrow", StringUtils.reverse("world hello"));
    }

    @Test
    public void testReverse_EmptyString() {
        assertEquals("", StringUtils.reverse(""));
    }

    @Test
    public void testReverse_NullInput() {
        assertNull(StringUtils.reverse(null));
    }

    @Test
    public void testReverse_SingleCharacter() {
        assertEquals("a", StringUtils.reverse("a"));
    }

    @Test
    public void testReverse_ChineseCharacters() {
        assertEquals("界世好你", StringUtils.reverse("你好世界"));
    }

    // ========== isPalindrome 方法测试 ==========

    @Test
    public void testIsPalindrome_True() {
        assertTrue(StringUtils.isPalindrome("racecar"));
    }

    @Test
    public void testIsPalindrome_CaseInsensitive() {
        assertTrue(StringUtils.isPalindrome("Aba"));
    }

    @Test
    public void testIsPalindrome_False() {
        assertFalse(StringUtils.isPalindrome("hello"));
    }

    @Test
    public void testIsPalindrome_EmptyString() {
        assertTrue(StringUtils.isPalindrome(""));
    }

    @Test
    public void testIsPalindrome_NullInput() {
        assertFalse(StringUtils.isPalindrome(null));
    }

    @Test
    public void testIsPalindrome_SingleCharacter() {
        assertTrue(StringUtils.isPalindrome("z"));
    }

    @Test
    public void testIsPalindrome_WithSpaces() {
        assertFalse(StringUtils.isPalindrome("race car"));
    }

    // ========== countVowels 方法测试 ==========

    @Test
    public void testCountVowels_AllVowels() {
        assertEquals(5, StringUtils.countVowels("aeiou"));
    }

    @Test
    public void testCountVowels_MixedCase() {
        assertEquals(3, StringUtils.countVowels("Hello World"));
    }

    @Test
    public void testCountVowels_NoVowels() {
        assertEquals(0, StringUtils.countVowels("xyz"));
    }

    @Test
    public void testCountVowels_EmptyString() {
        assertEquals(0, StringUtils.countVowels(""));
    }

    @Test
    public void testCountVowels_NullInput() {
        assertEquals(0, StringUtils.countVowels(null));
    }

    @Test
    public void testCountVowels_OnlyConsonants() {
        assertEquals(0, StringUtils.countVowels("bcdfg"));
    }

    @Test
    public void testCountVowels_UppercaseVowels() {
        assertEquals(5, StringUtils.countVowels("AEIOU"));
    }
}
