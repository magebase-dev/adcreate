<script>
  import { onDestroy, onMount } from "svelte";
  import initEditor from "../node_modules/edra/dist/edra/editor.js";
  import "../node_modules/edra/dist/edra/editor.css";
  import "../node_modules/edra/dist/edra/headless/style.css";
  import "../node_modules/edra/dist/edra/onedark.css";
  import { ImagePlaceholder } from "../node_modules/edra/dist/edra/extensions/image/ImagePlaceholder.js";
  import ImagePlaceholderComp from "../node_modules/edra/dist/edra/headless/components/ImagePlaceholder.svelte";
  import { ImageExtended } from "../node_modules/edra/dist/edra/extensions/image/ImageExtended.js";
  import ImageExtendedComp from "../node_modules/edra/dist/edra/headless/components/ImageExtended.svelte";
  import { VideoPlaceholder } from "../node_modules/edra/dist/edra/extensions/video/VideoPlaceholder.js";
  import VideoPlaceHolderComp from "../node_modules/edra/dist/edra/headless/components/VideoPlaceholder.svelte";
  import { VideoExtended } from "../node_modules/edra/dist/edra/extensions/video/VideoExtended.js";
  import VideoExtendedComp from "../node_modules/edra/dist/edra/headless/components/VideoExtended.svelte";
  import { AudioPlaceholder } from "../node_modules/edra/dist/edra/extensions/audio/AudioPlaceholder.js";
  import { AudioExtended } from "../node_modules/edra/dist/edra/extensions/audio/AudiExtended.js";
  import AudioPlaceHolderComp from "../node_modules/edra/dist/edra/headless/components/AudioPlaceHolder.svelte";
  import AudioExtendedComp from "../node_modules/edra/dist/edra/headless/components/AudioExtended.svelte";
  import { IFramePlaceholder } from "../node_modules/edra/dist/edra/extensions/iframe/IFramePlaceholder.js";
  import { IFrameExtended } from "../node_modules/edra/dist/edra/extensions/iframe/IFrameExtended.js";
  import IFramePlaceHolderComp from "../node_modules/edra/dist/edra/headless/components/IFramePlaceHolder.svelte";
  import IFrameExtendedComp from "../node_modules/edra/dist/edra/headless/components/IFrameExtended.svelte";
  import CodeBlockLowlight from "@tiptap/extension-code-block-lowlight";
  import { all, createLowlight } from "lowlight";
  import { SvelteNodeViewRenderer } from "svelte-tiptap";
  import CodeBlock from "../node_modules/edra/dist/edra/headless/components/CodeBlock.svelte";
  import slashcommand from "../node_modules/edra/dist/edra/extensions/slash-command/slashcommand.js";
  import SlashCommandList from "../node_modules/edra/dist/edra/headless/components/SlashCommandList.svelte";
  import TableOfContents, {
    getHierarchicalIndexes,
  } from "@tiptap/extension-table-of-contents";
  import ToC from "../node_modules/edra/dist/edra/headless/components/ToC.svelte";
  import { FileDrop } from "../node_modules/edra/dist/edra/extensions/HandleFileDrop.js";
  import {
    getHandleDropImage,
    getHandlePasteImage,
  } from "../node_modules/edra/dist/edra/utils.js";

  const lowlight = createLowlight(all);

  let tocItems = $state();
  let element = $state();

  let {
    editor = $bindable(),
    editable = true,
    content,
    onUpdate,
    autofocus = false,
    class: className,
    onFileSelect,
    onDropOrPaste,
    getAssets,
  } = $props();

  onMount(() => {
    editor = initEditor(
      element,
      content,
      [
        CodeBlockLowlight.configure({
          lowlight,
        }).extend({
          addNodeView() {
            return SvelteNodeViewRenderer(CodeBlock);
          },
        }),
        ImagePlaceholder(ImagePlaceholderComp),
        ImageExtended(ImageExtendedComp),
        VideoPlaceholder(VideoPlaceHolderComp),
        VideoExtended(VideoExtendedComp, onDropOrPaste),
        AudioPlaceholder(AudioPlaceHolderComp),
        AudioExtended(AudioExtendedComp, onDropOrPaste),
        IFramePlaceholder(IFramePlaceHolderComp),
        IFrameExtended(IFrameExtendedComp),
        slashcommand(SlashCommandList),
        FileDrop.configure({
          handler: onFileSelect,
          assetsGetter: getAssets,
        }),
        TableOfContents.configure({
          getIndex: getHierarchicalIndexes,
          onUpdate: (indexes) => {
            tocItems = indexes;
          },
          scrollParent: () => element || window,
        }),
      ],
      {
        onUpdate,
        onTransaction(props) {
          editor = undefined;
          editor = props.editor;
        },
        editable,
        autofocus,
      },
    );

    editor.setOptions({
      editorProps: {
        handlePaste: getHandlePasteImage(onDropOrPaste),
        handleDrop: getHandleDropImage(onDropOrPaste),
      },
    });
  });

  onDestroy(() => {
    if (editor) editor.destroy();
  });
</script>

{#if editor && !editor.isDestroyed}
  <ToC {editor} items={tocItems} />
{/if}

<div
  bind:this={element}
  role="button"
  tabindex="0"
  class={`edra-editor ${className}`}
></div>
