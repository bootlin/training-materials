# See the README file for usage instructions

#
# === Build verbosity ===
#
# Mimics kbuild: by default only a short "  TAG     target" line is printed for
# each step. Use "make V=1" to see the full commands, "make -s" to see nothing
# but warnings and errors.
#
ifeq ("$(origin V)", "command line")
  BUILD_VERBOSE = $(V)
endif

ifeq ($(BUILD_VERBOSE),1)
  Q    =
else
  Q    = @
endif

ifneq ($(findstring s,$(firstword -$(MAKEFLAGS))),)
  BUILD_SILENT = 1
endif

# $(call msg,TAG,file): print "  TAG     file", file relative to the tree.
# msg_sh is the same, as a shell command to use inside a recipe line.
msg_sh = $(if $(or $(BUILD_SILENT),$(filter 1,$(BUILD_VERBOSE))),:,printf '  %-7s %s\n' '$(1)' '$(patsubst $(CURDIR)/%,%,$(2))')
msg    = @$(call msg_sh,$(1),$(2))

# SELF_CALL avoids checking other instances, which fails with --jobs > 1.
# https://gitlab.com/inkscape/inkscape/-/issues/4716#note_1898150983
INKSCAPE = SELF_CALL=true inkscape
PDFLATEX = xelatex
DIA      = dia
EPSTOPDF = epstopdf
PDFTYPST = typst compile

# $(call dia,args): run dia, dropping its "x.dia --> x.svg" chatter (printed
# on stderr) while keeping any other message and the exit status.
dia = out=$$($(DIA) $(1) 2>&1); rc=$$?; \
	printf '%s\n' "$$out" | grep -v -e ' --> ' -e '^$$$$' >&2; exit $$rc

MAGICK := $(or $(shell which magick 2>/dev/null),$(shell which convert 2>/dev/null))

INKSCAPE_IS_NEW := $(shell $(INKSCAPE) --version | grep -q "^Inkscape 1" && echo YES)

ifeq ($(INKSCAPE_IS_NEW),YES)
INKSCAPE_PDF_OPT = -o
else
INKSCAPE_PDF_OPT = -A
endif

define sep


endef

include $(wildcard mk/*.mk)

# Output directory
OUTDIR   = $(CURDIR)/out

# Latex variable definitions
VARS = $(OUTDIR)/vars

# Environment for xelatex. TEXINPUTS lets it find the per-document copies of
# the .tex files (see "LaTeX documents"), the sources, common/ and the
# TEXDIR of the document (see "Documents").
ifneq ($(BUILD_VERBOSE),1)
TEXFOT_OPT = --quiet
endif
PDFLATEX_ENV = TEXINPUTS=$(OUTDIR)/$(basename $@):.:$(CURDIR):$(CURDIR)/common:$(CURDIR)/$(TEXDIR): \
	       texfot $(TEXFOT_OPT) --tee $(OUTDIR)/$(basename $@).fot

# Arguments passed to pdflatex
PDFLATEX_OPT = -shell-escape -file-line-error -halt-on-error

# Arguments passed to typst. Packages and fonts are used from the source tree,
# documents and pictures from $(OUTDIR).
PDFTYPST_OPT = --root . --package-path $(CURDIR)/typst --font-path=$(CURDIR)/typst/fonts --ignore-system-fonts
TRAINING_OPT = --input training
TRAINER_OPT     = $(if $(TRAINER),--input trainer=$(TRAINER))
SESSION_URL_OPT = $(if $(SESSION_URL),--input session_url=$(SESSION_URL))

default: help

FORCE:

# Files in $(OUTDIR) are never removed as intermediate files.
.SECONDARY:

#
# === Dependencies ===
#
# A document depends on all the files in the directories of its chapters
# (or labs), and on all the files in common/, typst/ and mk/. Slides also
# depend on slides/common/, labs on labs/common/ and agendas on agenda/.
# A file must therefore go:
#  - in the directory of its chapter or lab, if only one uses it,
#  - else in slides/common/, labs/common/ or agenda/, if only slides, labs
#    or agendas use it,
#  - else in common/.
#
GLOBAL_DEPS := $(shell find common typst mk -type f)

# $(call dir_deps,dirs): the files of the given directories.
dir_deps = $(filter-out %~,$(wildcard $(addsuffix /*,$(1))))

# The documents are built in $(OUTDIR), from where the pictures are used,
# generated from their source when needed (see "Picture generation").
# $(call latex_out,files) and $(call typst_out,files): the files to make in
# $(OUTDIR) for the given source files. Typst documents are compiled from
# copies of the .typ files, next to the pictures.
latex_out = $(addprefix $(OUTDIR)/,$(patsubst %.svg,%.pdf,$(patsubst %.dia,%.pdf,\
	$(filter %.svg %.dia %.png %.jpg %.pdf,$(1)))))
typst_out = $(addprefix $(OUTDIR)/,$(patsubst %.dia,%.svg,\
	$(filter %.svg %.dia %.png %.jpg %.pdf %.typ,$(1))))

# Prerequisites of all the documents, by backend.
LATEX_COMMON_DEPS := $(VARS) $(OUTDIR)/last-update.tex $(GLOBAL_DEPS) \
	$(call latex_out,$(wildcard common/*))
TYPST_COMMON_DEPS := $(VARS) $(GLOBAL_DEPS) \
	$(call typst_out,$(wildcard common/*) typst/local/common.typ)

# $(call latex_deps,dirs) and $(call typst_deps,dirs): prerequisites of a
# document made of the given directories.
latex_deps = $(call dir_deps,$(1)) $(call latex_out,$(call dir_deps,$(1)))
typst_deps = $(call dir_deps,$(1)) $(call typst_out,$(call dir_deps,$(1)))

#
# === Documents ===
#
# mk/<training>.mk list the chapters of the slides of each training
# (SLIDES.<training>) and the labs of each of its boards
# (LABS.<training>-<board>).
#
# A rule is generated below with $(eval) for each document: one for each
# list, one for each agenda, and one for each directory in slides/ and
# labs/ (but their common/) to build a single chapter or lab, with the
# first training that uses it. The rule gives the prerequisites of the
# document, adds it to TYPST_DOCS or LATEX_DOCS, and sets the variables
# used by the recipes:
#   TRAINING  the training: replaces __SESSION_NAME__, typst "training" input
#   CHAPTERS  Typst documents: the chapters
#   TEX       LaTeX documents: the .tex files, in order
#   TEXDIR    LaTeX documents: the directory of the files they use by name
#
ALL_TRAININGS := $(patsubst mk/%.mk,%,$(wildcard mk/*.mk))
ALL_BOARDS    := $(patsubst LABS.%,%,$(sort $(filter LABS.%,$(.VARIABLES))))

ALL_SLIDES        = $(foreach t,$(ALL_TRAININGS),$(if $(SLIDES.$(t)),full-$(t)-slides.pdf))
ALL_LABS          = $(patsubst %,full-%-labs.pdf,$(ALL_BOARDS))
ALL_AGENDAS       = $(patsubst agenda/%.tex,%.pdf,$(wildcard agenda/*-agenda.tex))
ALL_LABS_TARBALLS = $(patsubst %,%-labs.tar.xz,$(filter-out common,$(notdir $(wildcard lab-data/*))))

TYPST_DOCS :=
LATEX_DOCS :=

# $(call first_list,chapter,SLIDES|LABS): name of the first list with chapter.
first_list = $(firstword $(foreach n,$(if $(filter SLIDES,$(2)),$(ALL_TRAININGS),$(ALL_BOARDS)),$(if $(filter $(1),$($(2).$(n))),$(n))))

# $(call board_training,linux-kernel-bbb): linux-kernel
board_training = $(firstword $(foreach t,$(ALL_TRAININGS),$(if $(filter $(t)-%,$(1)),$(t))))

# Slides use Typst if the chapters specific to the training (not the common
# ones) have .typ files, LaTeX/Beamer otherwise.
COMMON_CHAPTERS = first-slides about-us last-slides initramfs beaglecam beagleboneblack-board boot-sequence-initramfs setup-lab board-setup-lab
is_typst = $(strip $(foreach c,$(filter-out $(COMMON_CHAPTERS) shopping-list% course-information%,$(1)),$(wildcard slides/$(c)/*.typ)))

# $(call slides_rule,document,training,chapters,LaTeX vars file)
define slides_rule
$(1): private TRAINING := $(2)
ifneq ($(call is_typst,$(3)),)
TYPST_DOCS += $(1)
$(1): private CHAPTERS := $(3)
$(1): $(call typst_deps,$(addprefix slides/,common first-slides $(3)))
else
LATEX_DOCS += $(1)
$(1): private TEX := slides/common/slide-header.tex $(4) $(foreach c,$(3),$(wildcard slides/$(c)/$(c).tex)) slides/common/slide-footer.tex
$(1): private TEXDIR := slides/common
$(1): $(call latex_deps,$(addprefix slides/,common $(3)))
endif
endef

# $(call labs_rule,document,<training>-<board>,labs,title file). Labs use
# <training>-<board> as __SESSION_NAME__, the name of their lab data. A single
# lab is built for the first <training>-<board> that has it, without the title
# page.
define labs_rule
LATEX_DOCS += $(1)
$(1): private TRAINING := $(2)
$(1): private TEX := common/$(call board_training,$(2))-vars.tex labs/common/$(2)-labs-vars.tex \
	labs/common/labs-header.tex $(4) $(foreach l,$(3),labs/$(l)/$(l).tex) labs/common/labs-footer.tex
$(1): private TEXDIR := labs/common
$(1): $(call latex_deps,$(addprefix labs/,common $(3)))
endef

# $(call agenda_rule,document,training): for agenda/<training>[-online][-fr]-agenda.tex
define agenda_rule
LATEX_DOCS += $(1)
$(1): private TRAINING := $(2)
$(1): private TEX := common/$(2)-vars.tex agenda/$(1:.pdf=.tex)
$(1): private TEXDIR := agenda
$(1): $(call latex_deps,agenda)
endef

$(foreach t,$(ALL_TRAININGS),$(if $(SLIDES.$(t)),$(eval $(call slides_rule,full-$(t)-slides.pdf,$(t),$(SLIDES.$(t)),\
	common/$(t)-vars.tex))))
$(foreach c,$(filter-out common,$(notdir $(wildcard slides/*))),$(eval $(call slides_rule,$(c)-slides.pdf,$(call first_list,$(c),SLIDES),$(c),\
	slides/common/single-subsection-slide-vars.tex)))
$(foreach b,$(ALL_BOARDS),$(eval $(call labs_rule,full-$(b)-labs.pdf,$(b),$(LABS.$(b)),labs/common/labs-title.tex)))
$(foreach l,$(filter-out common,$(notdir $(wildcard labs/*))),$(eval $(call labs_rule,$(l)-labs.pdf,$(call first_list,$(l),LABS),$(l),\
	labs/common/single-lab-header.tex)))
$(foreach a,$(ALL_AGENDAS),$(eval $(call agenda_rule,$(a),$(subst -online,,$(subst -fr,,$(a:-agenda.pdf=))))))

#
# === Typst documents ===
#
# The document always starts with first-slides, which includes the file of
# the trainer.
#
$(TYPST_DOCS): $(TYPST_COMMON_DEPS)
	$(call msg,GEN,$(OUTDIR)/$(basename $@).typ)
	$(Q)printf '#include "%s"\n' $(foreach c,first-slides $(filter-out first-slides,$(CHAPTERS)),$(wildcard slides/$(c)/$(c).typ)) \
		> $(OUTDIR)/$(basename $@).typ
	$(call msg,TYPST,$@)
	$(Q)cd $(OUTDIR) && $(PDFTYPST) $(PDFTYPST_OPT) $(TRAINING_OPT)=$(TRAINING) \
		$(TRAINER_OPT) $(SESSION_URL_OPT) $(basename $@).typ
	$(Q)cat $(OUTDIR)/$@ > $@

$(OUTDIR)/%.typ: %.typ
	$(Q)mkdir -p $(dir $@)
	$(Q)cp $< $@

#
# === LaTeX documents ===
#
# We generate $(OUTDIR)/<document>.tex with \input{} directives (instead of
# just concatenating all files) so that when there is an error, we are
# pointed at the right original file and the right line in that file. The
# files are copied with __SESSION_NAME__ replaced, in a directory of their
# own as the same file can be used by several documents built in parallel.
#
# The second run is for a correct table of contents and index. We use cat to
# overwrite the final destination file instead of mv, so that evince notices
# that the file has changed and automatically reloads it (which doesn't
# happen if we use mv here). This is called 'Maxime's feature'.
#
$(LATEX_DOCS): $(LATEX_COMMON_DEPS)
	$(call msg,GEN,$(OUTDIR)/$(basename $@).tex)
	$(Q)rm -rf $(OUTDIR)/$(basename $@)
	$(Q)mkdir -p $(OUTDIR)/$(basename $@)
	$(Q)( printf '\\input{last-update}\n\\input{$(VARS)}\n' ; \
	for f in $(TEX) ; do \
		b=$$(basename $$f .tex) ; \
		sed 's%__SESSION_NAME__%$(TRAINING)%' $$f > $(OUTDIR)/$(basename $@)/$$b.tex ; \
		printf '\\input{%s}\n' $$b ; \
	done ) > $(OUTDIR)/$(basename $@).tex
	$(call msg,XELATEX,$@)
	$(Q)cd $(OUTDIR) && $(PDFLATEX_ENV) $(PDFLATEX) $(PDFLATEX_OPT) ./$(basename $@).tex
	$(Q)cd $(OUTDIR) && $(PDFLATEX_ENV) $(PDFLATEX) $(PDFLATEX_OPT) ./$(basename $@).tex > /dev/null 2>&1
	$(Q)cat $(OUTDIR)/$@ > $@

#
# === Lab data archives ===
#
# Some files in lab-data/ have '%' in their name, which make cannot have as
# prerequisites: changes to them are not noticed.
#
$(foreach d,$(ALL_LABS_TARBALLS:-labs.tar.xz=),$(eval \
	$(d)-labs.tar.xz: $(shell find -L lab-data/$(d) -type f -not -name '*%*') utils/process-lab-data.sh))

$(ALL_LABS_TARBALLS): %-labs.tar.xz:
	$(call msg,TAR,$@)
	$(Q)rm -rf $(OUTDIR)/$*-labs
	$(Q)mkdir -p $(OUTDIR)/$*-labs
	$(Q)rsync --exclude=.git -a -k --delete --copy-links lab-data/$*/ $(OUTDIR)/$*-labs
	$(Q)fakeroot utils/process-lab-data.sh $(OUTDIR)/$*-labs
	$(Q)find $(OUTDIR)/$*-labs -name '*.xz' -exec unxz {} \;
	$(Q)(cd $(OUTDIR); tar Jcf $@ $*-labs)
	$(Q)mv $(OUTDIR)/$@ $@

#
# === Last update file generation ===
#
$(OUTDIR)/last-update.tex: FORCE
	$(Q)mkdir -p $(@D)
	$(Q)t=`git log -1 --format=%ct` && printf "\def \lastupdateen{%s}\n" "`(LANG=en_EN.UTF-8 date -d @$${t} +'%B %d, %Y')`" > $@.tmp
	$(Q)t=`git log -1 --format=%ct` && printf "\def \lastupdatefr{%s}\n" "`(LANG=fr_FR.UTF-8 date -d @$${t} +'%d %B %Y')`" >> $@.tmp
	$(Q)if ! cmp -s $@ $@.tmp ; then $(call msg_sh,GEN,$@) ; mv $@.tmp $@ ; else rm $@.tmp ; fi

#
# === Picture generation ===
#

$(OUTDIR)/%.pdf: %.svg
	$(call msg,INKSCAPE,$@)
	$(Q)mkdir -p $(dir $@)
ifneq ($(BUILD_VERBOSE),1)
	$(Q)$(INKSCAPE) -D $(INKSCAPE_PDF_OPT) $@ $< > /dev/null 2>&1
else
	$(Q)$(INKSCAPE) -D $(INKSCAPE_PDF_OPT) $@ $<
endif

$(OUTDIR)/%.pdf: $(OUTDIR)/%.eps
	$(call msg,EPSTOPDF,$@)
	$(Q)mkdir -p $(dir $@)
	$(Q)$(EPSTOPDF) --outfile=$@ $^

$(OUTDIR)/%.eps: %.dia
	$(call msg,DIA,$@)
	$(Q)mkdir -p $(dir $@)
	$(Q)$(call dia,-e $@ -t eps $^)

$(OUTDIR)/%.svg: %.svg
	@mkdir -p $(dir $@)
	@cp $^ $@

$(OUTDIR)/%.svg: %.dia
	$(call msg,DIA,$@)
	$(Q)mkdir -p $(dir $@)
	$(Q)$(call dia,-e $@ -t svg $^)

$(OUTDIR)/%.png: %.png
	@mkdir -p $(dir $@)
	@cp $^ $@

$(OUTDIR)/%.jpg: %.jpg
	$(call msg,MAGICK,$@)
	$(Q)mkdir -p $(dir $@)
	$(Q)$(MAGICK) $^ -colorspace sRGB -resize '987x1754>' -filter Cubic -quality 65 -sampling-factor 2x2 -strip $@

$(OUTDIR)/%.pdf: %.pdf
	@mkdir -p $(dir $@)
	@cp $^ $@

#
# === Misc targets ===
#

$(VARS): FORCE
	$(Q)mkdir -p $(dir $@)
	$(Q)/bin/echo "\def \sessionurl {$(patsubst %/,%,$(SESSION_URL))}" > $@.tmp
	$(Q)/bin/echo "\def \trainer {$(TRAINER)}" >> $@.tmp
	$(Q)if ! cmp -s $@ $@.tmp ; then $(call msg_sh,GEN,$@) ; mv $@.tmp $@ ; else rm $@.tmp ; fi

clean:
	$(call msg,CLEAN,$(patsubst $(CURDIR)/%,%,$(OUTDIR)) *.pdf *-labs *.xz)
	$(Q)$(RM) -rf $(OUTDIR) *.pdf *-labs *.xz

all: $(ALL_SLIDES) $(ALL_LABS) $(ALL_AGENDAS) $(ALL_LABS_TARBALLS)

list-courses:
	@echo $(ALL_TRAININGS)

.PHONY: $(ALL_TRAININGS)
$(foreach t,$(ALL_TRAININGS),$(eval $(t): $(filter full-$(t)-%,$(ALL_SLIDES) $(ALL_LABS)) $(filter $(t)-%,$(ALL_AGENDAS) $(ALL_LABS_TARBALLS))))

HELP_FIELD_FORMAT = " %-36s %s\n"

help:
	@echo "Available targets:"
	@echo
	@echo "Slides (backend selected automatically: Typst if .typ files exist, LaTeX otherwise):"
	$(foreach p,$(ALL_SLIDES),\
		@printf $(HELP_FIELD_FORMAT) "$(p)" "Complete slides for the '$(patsubst full-%-slides.pdf,%,$(p))' course"$(sep))
	@echo
	@echo "Labs:"
	$(foreach p,$(ALL_LABS),\
		@printf $(HELP_FIELD_FORMAT) "$(p)" "Complete labs for the '$(patsubst full-%-labs.pdf,%,$(p))' course"$(sep))
	@echo
	@echo "Agendas:"
	$(foreach p,$(ALL_AGENDAS),\
		@printf $(HELP_FIELD_FORMAT) "$(p)" "Agenda for the '$(patsubst %-agenda.pdf,%,$(p))' course"$(sep))
	@echo
	@echo "Tarballs:"
	$(foreach p,$(ALL_LABS_TARBALLS),\
		@printf $(HELP_FIELD_FORMAT) "$(p)" "Lab data for the '$(patsubst %-labs.tar.xz,%,$(p))' course"$(sep))
	@echo
	@printf $(HELP_FIELD_FORMAT) "<some-chapter>-slides.pdf" "Slides for a particular chapter in slides/"
	@printf $(HELP_FIELD_FORMAT) "<some-chapter>-labs.pdf" "Labs for a particular chapter in labs/"
	@echo
	@printf $(HELP_FIELD_FORMAT) "list-courses" "List all courses"
	@printf $(HELP_FIELD_FORMAT) "<course>" "Slides, labs, agendas and tarballs for the course"
	@printf $(HELP_FIELD_FORMAT) "linux-kernel" "Slides, labs, agendas and tarballs for all variants of the course"

.PHONY: default all clean help list-courses FORCE
