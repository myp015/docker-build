using System;
using System.IO;
using System.Text.RegularExpressions;

namespace EmbyPatch2
{
    // ===================================================================
    // JS patch 模式：复刻 amilys 前端破解（带命中校验，防上游改动静默失效）
    // 用法: EmbyPatch2 js <输入JS文件> <输出JS文件>
    //   - connectionmanager.js: validateDevice URL→本地 /?, 缓存365, 伪造成功
    //   - embypremiere.js: getStatus→本地 /, 伪造 Lifetime 响应
    //   - usersettingsbuilder.js: 侧边栏默认关闭
    // 由文件名自动识别处理逻辑
    // ===================================================================
    internal static class JsPatcher
    {
        public static int Patch(string input, string output)
        {
            var s = File.ReadAllText(input);
            var name = Path.GetFileName(input);
            string outS;
            bool ok = true;

            switch (name)
            {
                case "connectionmanager.js":
                    (outS, ok) = PatchConnectionManager(s);
                    break;
                case "embypremiere.js":
                    (outS, ok) = PatchEmbyPremiere(s);
                    break;
                case "usersettingsbuilder.js":
                    outS = PatchUserSettingsBuilder(s);
                    break;
                default:
                    outS = s;
                    break;
            }

            if (!ok)
            {
                Console.Error.WriteLine($"  !! [JS] {name} 关键 patch 点未命中，中断构建以防静默失效");
                return 2;
            }

            File.WriteAllText(output, outS);
            Console.WriteLine($"  [JS] {name}: {s.Length} -> {outS.Length} chars");
            return 0;
        }

        static (string result, int count) ReplaceWithCount(string src, string oldVal, string newVal)
        {
            int count = 0;
            int idx = 0;
            while ((idx = src.IndexOf(oldVal, idx, StringComparison.Ordinal)) >= 0)
            {
                count++;
                idx += oldVal.Length;
            }
            return (count > 0 ? src.Replace(oldVal, newVal) : src, count);
        }

        static (string, bool) PatchConnectionManager(string s)
        {
            // 1. validateDevice URL → 本地 /?
            (s, var c1) = ReplaceWithCount(s, "https://mb3admin.com/admin/service/registration/validateDevice?", "/?");
            // 2. cacheExpirationDays 用 response 的 → 写死 365
            (s, var c2a) = ReplaceWithCount(s, "cacheExpirationDays:response.cacheExpirationDays", "cacheExpirationDays:365");
            (s, var c2b) = ReplaceWithCount(s, "cacheExpirationDays:0", "cacheExpirationDays:365");
            // 3. 失败状态伪造为 200（成功）
            (s, var c3) = ReplaceWithCount(s, "(response||{}).status", "200");
            // 4. lastValidDate 失败标记 -1 → Date.now()（永远有效）
            (s, var c4) = ReplaceWithCount(s, "lastValidDate:-1", "lastValidDate:Date.now()");

            Console.WriteLine($"  [JS] connectionmanager.js 命中: url={c1}, cacheResp={c2a}, cache0={c2b}, status={c3}, lastValid={c4}");
            bool ok = c1 > 0 && (c2a + c2b) > 0 && c3 > 0 && c4 > 0;
            return (s, ok);
        }

        static (string, bool) PatchEmbyPremiere(string s)
        {
            // 1. getStatus URL → 本地 /
            (s, var c1) = ReplaceWithCount(s, "https://mb3admin.com/admin/service/registration/getStatus", "/");

            // 2. getStatus 紧邻的 response.json() → 本地伪造 Lifetime（兼容压缩变量名与空白差异）
            const string fake = "{\"deviceStatus\": \"0\",\"planType\": \"Lifetime\",\"subscriptions\": {\"home\": \"opve.cn\",\"key\": 433493451}}";
            var fetchRegex = new Regex(
                @"(fetch\s*\(\s*""/""\s*,\s*\{\s*method\s*:\s*""POST""\s*,\s*body\s*:\s*[^,}]+\s*,\s*headers\s*:\s*\{\s*""Content-Type""\s*:\s*""application/x-www-form-urlencoded""\s*\}\s*\}\s*\)\s*\.then\s*\()\s*(?:function\s*\(\s*([A-Za-z_$][\w$]*)\s*\)\s*\{\s*return\s+\2\.json\s*\(\s*\)\s*;?\s*\}|\(?\s*([A-Za-z_$][\w$]*)\s*\)?\s*=>\s*(?:\{\s*return\s+\3\.json\s*\(\s*\)\s*;?\s*\}|\3\.json\s*\(\s*\)))\s*(\))",
                RegexOptions.Singleline);

            int c2 = 0;
            s = fetchRegex.Replace(s, m =>
            {
                c2++;
                return m.Groups[1].Value + "function(){return " + fake + "}" + m.Groups[4].Value;
            });

            Console.WriteLine($"  [JS] embypremiere.js 命中: url={c1}, fakeJson={c2}");
            bool ok = c1 > 0 && c2 > 0;
            return (s, ok);
        }

        // 侧边栏默认关闭：drawerStyle/settingsDrawerStyle 默认值 docked → closed
        // （源码级修改，首次访问即关闭；用户后续操作仍覆盖记录值）
        static string PatchUserSettingsBuilder(string s)
        {
            (s, var c1) = ReplaceWithCount(s, "get(\"drawerstyle\",!1)||\"docked\"", "get(\"drawerstyle\",!1)||\"closed\"");
            (s, var c2) = ReplaceWithCount(s, "get(\"settingsdrawerstyle\",!1)||\"docked\"", "get(\"settingsdrawerstyle\",!1)||\"closed\"");
            Console.WriteLine($"  [JS] usersettingsbuilder.js 命中: drawer={c1}, settingsDrawer={c2}");
            if (c1 == 0 || c2 == 0)
            {
                Console.WriteLine("  !! [JS] usersettingsbuilder.js 部分替换未命中（非核心破解项，继续构建）");
            }
            return s;
        }
    }
}
