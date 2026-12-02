// index.d.ts

/**
 * ScSendOptions 定义了推送函数的可选参数
 *
 * 说明：tags / short 在 SCT、SC3、Max 三个平台都支持；
 * noip / channel / openid 仅 SCT 使用，SC3 与 Max 会忽略这些字段。
 */
export interface ScSendOptions {
    /** SC3 与 Max 专用：标签列表，多个标签使用竖线分隔 */
    tags?: string;
    /** SC3 / SCT / Max：消息卡片的简短描述 */
    short?: string;
    /** SCT 专用：是否隐藏调用IP，1为隐藏 */
    noip?: 1;
    /** SCT 专用：推送使用的消息通道，多个通道值用竖线隔开 */
    channel?: string;
    /** SCT 专用：消息抄送的 openid，多个 openid 用逗号或竖线分隔 */
    openid?: string;
}

/**
 * ScSendResponse 定义了推送函数返回的响应结果
 */
export interface ScSendResponse {
    /** 返回的状态码 */
    code: number;
    /** 返回的消息 */
    message: string;
    /** 可选的返回数据 */
    data?: any;
}

/**
 * 调用 Server 酱的推送函数
 *
 * SendKey 的前缀决定推送入口，无需区分版本：
 * - `scx-<uid>-...`  → Server酱 Max
 * - `sctp<uid>t...`  → Server酱³ (SC3)
 * - 其余（`SCT...`） → Server酱 Turbo
 *
 * @param sendkey Server 酱的 SendKey
 * @param title 推送的标题
 * @param desp 推送的正文内容，默认为空字符串
 * @param options 推送的额外选项
 * @returns 返回推送结果的 Promise
 */
export function scSend(
    sendkey: string,
    title: string,
    desp?: string,
    options?: ScSendOptions
): Promise<ScSendResponse>;

/**
 * 根据 SendKey 前缀解析出推送入口 URL（不做网络请求）。
 * Key 以 scx- 或 sctp 开头但格式非法时抛出 Error。
 */
export function resolveUrl(sendkey: string): string;
