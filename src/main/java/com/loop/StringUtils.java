package com.loop;

/**
 * 字符串工具类，提供常用的字符串操作方法。
 */
public final class StringUtils {

    private StringUtils() {
        // 工具类，禁止实例化
    }

    /**
     * 反转字符串。
     *
     * @param str 输入字符串，可能为 null
     * @return 反转后的字符串；若输入为 null 则返回 null
     */
    public static String reverse(String str) {
        if (str == null) {
            return null;
        }
        return new StringBuilder(str).reverse().toString();
    }

    /**
     * 判断字符串是否为回文（忽略大小写）。
     * 回文指正读和反读都相同的字符串，如 "Aba"、"racecar"。
     *
     * @param str 输入字符串，可能为 null
     * @return 若是回文返回 true；空串视为回文；null 返回 false
     */
    public static boolean isPalindrome(String str) {
        if (str == null) {
            return false;
        }
        // 忽略大小写比较字符串与其反转是否相等
        return str.equalsIgnoreCase(new StringBuilder(str).reverse().toString());
    }

    /**
     * 统计字符串中元音字母（a, e, i, o, u, 不区分大小写）的出现次数。
     *
     * @param str 输入字符串，可能为 null
     * @return 元音字母总数；若输入为 null 则返回 0
     */
    public static int countVowels(String str) {
        if (str == null) {
            return 0;
        }
        int count = 0;
        String lower = str.toLowerCase();
        for (int i = 0; i < lower.length(); i++) {
            char ch = lower.charAt(i);
            if (ch == 'a' || ch == 'e' || ch == 'i' || ch == 'o' || ch == 'u') {
                count++;
            }
        }
        return count;
    }
}
