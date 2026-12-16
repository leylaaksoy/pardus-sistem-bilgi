# Makefile - sistem bilgi aracini derler

CC      = gcc
CFLAGS  = -Wall -Wextra -std=gnu11 -O2
HEDEF   = bilgi
KAYNAKLAR = src/main.c src/bellek.c src/cpu.c src/disk.c src/surec.c
NESNELER  = $(KAYNAKLAR:.c=.o)

# "make" yazilinca calisan ilk hedef
all: $(HEDEF)

# .o dosyalarini birlestirip programi olusturur
$(HEDEF): $(NESNELER)
	$(CC) $(CFLAGS) -o $@ $^

# Her .c dosyasini ayri ayri .o dosyasina derler
src/%.o: src/%.c src/bilgi.h
	$(CC) $(CFLAGS) -c $< -o $@

# Derlenmis dosyalari temizler
clean:
	rm -f $(NESNELER) $(HEDEF)

.PHONY: all clean