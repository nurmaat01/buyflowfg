import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardFooter, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";

export default function HomePage() {
  return (
    <div className="max-w-7xl mx-auto px-6 py-12">
      {/* Hero Section */}
      <section className="text-center mb-16">
        <h1 className="text-5xl font-bold text-balance tracking-tight mb-6">
          BuyFlow — Профессиональный сервис байерских закупок
        </h1>
        <p className="text-xl text-neutral-600 max-w-2xl mx-auto leading-relaxed">
          Мы помогаем клиентам из Казахстана заказывать товары из зарубежных интернет-магазинов с полным контролем стоимости, статусов и доставки.
        </p>
        <div className="mt-8 flex justify-center gap-4">
          <Button size="lg" className="px-8">
            Создать заявку
          </Button>
          <Button variant="outline" size="lg">
            Как это работает
          </Button>
        </div>
      </section>

      {/* Statistics / Trust indicators */}
      <section className="grid grid-cols-1 md:grid-cols-4 gap-6 mb-16 text-center">
        <div className="p-4 bg-neutral-100 rounded-xl">
          <div className="text-2xl font-bold text-primary">0+</div>
          <div className="text-sm text-neutral-500 mt-1">Обработано заявок</div>
        </div>
        <div className="p-4 bg-neutral-100 rounded-xl">
          <div className="text-2xl font-bold text-primary">24/7</div>
          <div className="text-sm text-neutral-500 mt-1">Поддержка клиентов</div>
        </div>
        <div className="p-4 bg-neutral-100 rounded-xl">
          <div className="text-2xl font-bold text-primary">100%</div>
          <div className="text-sm text-neutral-500 mt-1">Прозрачность расчетов</div>
        </div>
        <div className="p-4 bg-neutral-100 rounded-xl">
          <div className="text-2xl font-bold text-primary">KZT</div>
          <div className="text-sm text-neutral-500 mt-1">Оплата в тенге</div>
        </div>
      </section>

      {/* How it works */}
      <section className="mb-16">
        <div className="flex justify-between items-end mb-8">
          <div>
            <h2 className="text-3xl font-bold tracking-tight">Как работает BuyFlow</h2>
            <p className="text-neutral-500">Четыре простых шага к вашему заказу</p>
          </div>
        </div>
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-8">
          {[
            {
              number: "01",
              title: "Заявка",
              desc: "Укажите ссылку на товар, количество и валюту.",
            },
            {
              number: "02",
              title: "Расчет",
              desc: "Мы считаем итоговую стоимость с учетом курса и тарифа.",
            },
            {
              number: "03",
              title: "Оплата",
              desc: "Подтвердите заказ через безопасный платежный шлюз.",
            },
            {
              number: "04",
              title: "Доставка",
              desc: "Отслеживайте статус заказа в реальном времени.",
            },
          ].map((step) => (
            <Card key={step.number} className="p-8 hover:border-accent/50 transition-colors">
              <CardHeader className="pb-4">
                <div className="flex items-center gap-3 mb-4">
                  <Badge variant="primary">{step.number}</Badge>
                  <CardTitle className="text-lg">{step.title}</CardTitle>
                </div>
              </CardHeader>
              <CardContent className="text-neutral-600 leading-relaxed">
                {step.desc}
              </CardContent>
            </Card>
          ))}
        </div>
      </section>

      {/* CTA */}
      <section className="bg-primary text-primary-foreground rounded-2xl p-12 md:p-16 text-center">
        <h2 className="text-4xl font-bold mb-4">Готовы заказать товар из-за границы?</h2>
        <p className="text-primary-foreground/80 mb-8 max-w-xl mx-auto">
          Создайте заявку и получите точный расчет стоимости за 5 минут.
        </p>
        <Button variant="accent" size="lg" className="px-10 py-3">
          Начать оформление
        </Button>
      </section>
    </div>
  );
}
