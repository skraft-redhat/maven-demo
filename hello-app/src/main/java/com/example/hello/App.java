package com.example.hello;

import com.example.greeting.Greeter;
import org.apache.commons.lang3.StringUtils;

public class App {
    public static void main(String[] args) {
        String name = args.length > 0 ? String.join(" ", args) : "world";
        System.out.println(Greeter.greet(StringUtils.capitalize(name)));

        // Show which artifacts were actually resolved, so the audience can see the repo's effect.
        System.out.println();
        System.out.println("commons-lang3 jar : " + jarOf(StringUtils.class));
        System.out.println("hello-lib jar     : " + jarOf(Greeter.class));
    }

    private static String jarOf(Class<?> c) {
        String path = c.getProtectionDomain().getCodeSource().getLocation().getPath();
        return path.substring(path.lastIndexOf('/') + 1);
    }
}
