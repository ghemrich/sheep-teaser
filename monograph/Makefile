PDFLATEX = pdflatex -interaction=nonstopmode -halt-on-error

.PHONY: all clean

all: main.pdf

main.pdf: main.tex macros.tex $(wildcard ch*.tex)
	$(PDFLATEX) main.tex
	$(PDFLATEX) main.tex

clean:
	rm -f *.aux *.log *.toc *.out *.fls *.fdb_latexmk *.synctex.gz main.pdf
