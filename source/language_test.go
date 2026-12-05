package main

import "testing"

func TestLanguageFromLocale(t *testing.T) {
	tests := []struct {
		name, input, want string
	}{
		{"Korean", "LANG=ko_KR.UTF-8", "ko"},
		{"German messages", "LC_MESSAGES=de_DE", "de"},
		{"Simplified Chinese", "LANG=zh_CN.UTF-8", "zh-Hans"},
		{"Japanese", "LANG=ja_JP", "ja"},
		{"Unsupported locale", "LANG=C", ""},
		{"No locale", "QNX 6.5.0", ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := languageFromLocale(tt.input); got != tt.want {
				t.Fatalf("languageFromLocale(%q) = %q, want %q", tt.input, got, tt.want)
			}
		})
	}
}
